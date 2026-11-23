import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { BOARD_SPEC } from '../src/game-engine/board-topology';
import { GameEngine } from '../src/game-engine/engine';
import {
  GOAL_PROGRESS,
  STEPS_TO_OWN_FICHA,
  progressToTrackIndex,
  progressToZone,
} from '../src/game-engine/path-calculator';
import { CryptoDiceRng, SequenceTestRng } from '../src/game-engine/rng';
import {
  assertRulesApprovedForProduction,
  createPendingRuleSetConfig,
} from '../src/game-engine/rules.config';
import { CreateGameInput, GameEvent } from '../src/game-engine/types';

describe('Não Te Errites — Fase 3 (Motor de Jogo Configurável Server-Authoritative)', () => {
  const engine = new GameEngine();

  describe('1. Topologia Aprovada (80 Casas Anti-horário + Corredores 1..9)', () => {
    it('alinha passo 0 (F de saída) e passo 75 (FICHA própria) para todos os 4 jogadores na Disposição Original Anti-horário', () => {
      const colors = ['BLUE', 'PURPLE', 'GREEN', 'RED'] as const;
      for (const color of colors) {
        const spec = BOARD_SPEC.orientation.players[color];
        expect(progressToTrackIndex(color, 0)).toBe(spec.startTrackIndex);
        expect(progressToTrackIndex(color, STEPS_TO_OWN_FICHA)).toBe(spec.fichaTrackIndex);
        expect(progressToTrackIndex(color, 76)).toBeNull();
        expect(progressToZone(75)).toBe('PERIMETER');
        expect(progressToZone(76)).toBe('CORRIDOR');
        expect(progressToZone(84)).toBe('CORRIDOR');
        expect(progressToZone(GOAL_PROGRESS)).toBe('GOAL');
      }
    });

    it('bloqueia arranque em produção enquanto regras tradicionais estiverem PENDING_PO_APPROVAL (ADR-008)', () => {
      const pending = createPendingRuleSetConfig();
      expect(pending.approvalStatus).toBe('PENDING_PO_APPROVAL');
      expect(pending.pendingRuleIds.length).toBeGreaterThan(0);
      expect(() => assertRulesApprovedForProduction(pending)).toThrow(/ADR-008/);

      const approved = {
        ...pending,
        approvalStatus: 'APPROVED_BY_PO' as const,
        pendingRuleIds: [],
      };
      expect(() => assertRulesApprovedForProduction(approved)).not.toThrow();
    });

    it('gera dados seguros no servidor exclusivamente dentro de [1..6]', () => {
      const rng = new CryptoDiceRng();
      const seen = new Set<number>();
      for (let i = 0; i < 300; i++) {
        const v = rng.roll(6);
        expect(v).toBeGreaterThanOrEqual(1);
        expect(v).toBeLessThanOrEqual(6);
        seen.add(v);
      }
      expect(seen.size).toBe(6);
    });
  });

  describe('2. Configurabilidade das Regras (Zero Hardcoding)', () => {
    const twoPlayerInput: CreateGameInput = {
      gameId: 'game-cfg-1',
      mode: 'TWO_PLAYERS',
      players: [
        { userId: 'u1', username: 'Azul' },
        { userId: 'u2', username: 'Verde' },
      ],
    };

    it('permite configurar saída da base com [6] ou [1, 6]', () => {
      const cfgOnly6 = createPendingRuleSetConfig({ baseExitRollValues: [6] });
      let { state } = engine.createGame(twoPlayerInput, cfgOnly6);
      ({ state } = engine.rollDice(state, 'u1', state.seq, new SequenceTestRng([1]), cfgOnly6));
      // Com 1 não sai da base -> turno passa automaticamente para u2
      expect(state.turnIndex).toBe(1);
      expect(state.turnPhase).toBe('AWAITING_ROLL');

      const cfg1or6 = createPendingRuleSetConfig({ baseExitRollValues: [1, 6] });
      ({ state } = engine.createGame(twoPlayerInput, cfg1or6));
      ({ state } = engine.rollDice(state, 'u1', state.seq, new SequenceTestRng([1]), cfg1or6));
      // Com [1, 6] configurado, 1 gera 4 movimentos legais de saída da base
      expect(state.turnIndex).toBe(0);
      expect(state.turnPhase).toBe('AWAITING_MOVE');
      expect(state.legalMoves).toHaveLength(4);
    });

    it('aplica política configurável de penalização por lançamentos repetidos (ex.: 3x seis)', () => {
      const cfgPenalty = createPendingRuleSetConfig({
        baseExitRollValues: [6],
        extraTurnOnRollValues: [6],
        maxConsecutiveBonusRolls: 3,
        consecutiveRollPenalty: 'LOSE_TURN',
      });

      let { state } = engine.createGame(twoPlayerInput, cfgPenalty);
      const rng = new SequenceTestRng([6, 6, 6]);

      // 1.º seis -> sai peça 0
      ({ state } = engine.rollDice(state, 'u1', state.seq, rng, cfgPenalty));
      ({ state } = engine.applyMove(state, 'u1', 0, state.seq, cfgPenalty));
      expect(state.turnIndex).toBe(0);

      // 2.º seis -> avança peça 0
      ({ state } = engine.rollDice(state, 'u1', state.seq, rng, cfgPenalty));
      ({ state } = engine.applyMove(state, 'u1', 0, state.seq, cfgPenalty));
      expect(state.turnIndex).toBe(0);

      // 3.º seis consecutivo -> penalização configurada passa o turno para u2
      const res3 = engine.rollDice(state, 'u1', state.seq, rng, cfgPenalty);
      expect(res3.events.some((e) => e.type === 'CONSECUTIVE_ROLL_PENALTY')).toBe(true);
      expect(res3.state.turnIndex).toBe(1);
      expect(res3.state.turnPhase).toBe('AWAITING_ROLL');
    });

    it('respeita casas seguras (F/FICHA) e captura configurável em casa normal', () => {
      const cfg = createPendingRuleSetConfig({
        baseExitRollValues: [6],
        safeCellPolicy: 'F_AND_FICHA',
        captureEnabled: true,
        extraTurnOnCapture: true,
      });

      let { state } = engine.createGame(twoPlayerInput, cfg);
      // Posiciona peça 0 de u1 (BLUE) em progress 1 -> trackIndex 9 (casa normal)
      // Posiciona peça 0 de u2 (GREEN) em progress 40 -> trackIndex (50 - 40) = 10 (F do Azul, casa segura)
      state.players[0].pieces[0] = { pieceIndex: 0, zone: 'PERIMETER', progress: 0, trackIndex: 10 };
      state.players[1].pieces[0] = { pieceIndex: 0, zone: 'PERIMETER', progress: 41, trackIndex: 9 };

      // u1 tira 1 -> move de trackIndex 10 para trackIndex 9 (casa normal com peça do Verde) -> captura + jogada extra!
      ({ state } = engine.rollDice(state, 'u1', state.seq, new SequenceTestRng([1]), cfg));
      const moveRes = engine.applyMove(state, 'u1', 0, state.seq, cfg);

      expect(moveRes.events.some((e) => e.type === 'PIECE_CAPTURED')).toBe(true);
      expect(moveRes.state.players[1].pieces[0].zone).toBe('BASE');
      expect(moveRes.state.players[0].capturesCount).toBe(1);
      // extraTurnOnCapture=true mantém turno em u1 mesmo tendo tirado 1
      expect(moveRes.state.turnIndex).toBe(0);
    });

    it('suporta políticas configuráveis de chegada na META (BLOCK_MOVE vs BOUNCE_BACK)', () => {
      const baseCfg = createPendingRuleSetConfig({ overshootPolicy: 'BLOCK_MOVE' });
      let { state } = engine.createGame(twoPlayerInput, baseCfg);
      state.players[0].pieces[0] = { pieceIndex: 0, zone: 'CORRIDOR', progress: 83, trackIndex: null };

      // Faltam 2 casas (83 -> 85); com 5 em BLOCK_MOVE não pode mover -> turno passa
      const blocked = engine.rollDice(state, 'u1', state.seq, new SequenceTestRng([5]), baseCfg);
      expect(blocked.state.turnIndex).toBe(1);

      // Em BOUNCE_BACK, 83 + 5 = 88 -> overshoot 3 -> recua para 85 - 3 = 82
      const bounceCfg = createPendingRuleSetConfig({ overshootPolicy: 'BOUNCE_BACK' });
      ({ state } = engine.createGame(twoPlayerInput, bounceCfg));
      state.players[0].pieces[0] = { pieceIndex: 0, zone: 'CORRIDOR', progress: 83, trackIndex: null };
      ({ state } = engine.rollDice(state, 'u1', state.seq, new SequenceTestRng([5]), bounceCfg));
      ({ state } = engine.applyMove(state, 'u1', 0, state.seq, bounceCfg));
      expect(state.players[0].pieces[0].progress).toBe(82);
    });
  });

  describe('3. Anti-Batota, Validação Server-Side, Desistência e Replay Determinístico', () => {
    const fourPlayerInput: CreateGameInput = {
      gameId: 'game-4p-audit',
      mode: 'FOUR_PLAYERS',
      players: [
        { userId: 'p1', username: 'Azul' },
        { userId: 'p2', username: 'Roxo' },
        { userId: 'p3', username: 'Verde' },
        { userId: 'p4', username: 'Vermelho' },
      ],
    };

    it('rejeita jogadas fora de turno, sequências repetidas (replay) e peças ilegais', () => {
      const cfg = createPendingRuleSetConfig({ baseExitRollValues: [6] });
      let { state } = engine.createGame(fourPlayerInput, cfg);

      // Jogador errado tenta lançar dado
      expect(() => engine.rollDice(state, 'p2', state.seq, new SequenceTestRng([6]), cfg)).toThrow();

      // Sequência antiga / adulterada rejeitada
      expect(() => engine.rollDice(state, 'p1', 999, new SequenceTestRng([6]), cfg)).toThrow();

      // Lançamento válido -> fase AWAITING_MOVE
      ({ state } = engine.rollDice(state, 'p1', state.seq, new SequenceTestRng([6]), cfg));

      // Tentar lançar novamente durante AWAITING_MOVE é rejeitado
      expect(() => engine.rollDice(state, 'p1', state.seq, new SequenceTestRng([6]), cfg)).toThrow();

      // Peça fora de índice [0..3] é rejeitada
      expect(() => engine.applyMove(state, 'p1', 9, state.seq, cfg)).toThrow();
    });

    it('trata desistência em 4J continuando a partida até restar 1 jogador', () => {
      const cfg = createPendingRuleSetConfig();
      let { state } = engine.createGame(fourPlayerInput, cfg);
      ({ state } = engine.resignPlayer(state, 'p1', state.seq, cfg));
      expect(state.turnPhase).toBe('AWAITING_ROLL');
      expect(state.turnIndex).toBe(1);
      expect(state.players[0].status).toBe('FORFEITED');

      ({ state } = engine.resignPlayer(state, 'p2', state.seq, cfg));
      ({ state } = engine.resignPlayer(state, 'p3', state.seq, cfg));
      expect(state.turnPhase).toBe('FINISHED');
      expect(state.result?.winnerUserId).toBe('p4');
      expect(state.result?.endReason).toBe('FORFEIT');
    });

    it('simula 40 partidas completas aleatórias (2J e 4J) validando invariantes e replay determinístico 100% idêntico', () => {
      const cfg = createPendingRuleSetConfig({
        baseExitRollValues: [1, 6],
        extraTurnOnRollValues: [6],
        extraTurnOnCapture: true,
        overshootPolicy: 'BLOCK_MOVE',
      });
      const rng = new CryptoDiceRng();

      for (let match = 0; match < 40; match++) {
        const isTwo = match % 2 === 0;
        const input: CreateGameInput = isTwo
          ? {
              gameId: `fuzz-2p-${match}`,
              mode: 'TWO_PLAYERS',
              players: [
                { userId: 'a', username: 'A' },
                { userId: 'b', username: 'B' },
              ],
            }
          : {
              gameId: `fuzz-4p-${match}`,
              mode: 'FOUR_PLAYERS',
              players: [
                { userId: 'a', username: 'A' },
                { userId: 'b', username: 'B' },
                { userId: 'c', username: 'C' },
                { userId: 'd', username: 'D' },
              ],
            };

        const init = engine.createGame(input, cfg);
        let state = init.state;
        const allEvents: GameEvent[] = [...init.events];

        let guard = 0;
        while (state.turnPhase !== 'FINISHED' && guard < 4000) {
          guard += 1;
          const actor = state.players[state.turnIndex].userId;
          const rolled = engine.rollDice(state, actor, state.seq, rng, cfg);
          state = rolled.state;
          allEvents.push(...rolled.events);

          if (state.turnPhase === 'AWAITING_MOVE') {
            // Escolhe a peça legal mais avançada
            const best = [...state.legalMoves].sort((x, y) => y.toProgress - x.toProgress)[0];
            const moved = engine.applyMove(state, actor, best.pieceIndex, state.seq, cfg);
            state = moved.state;
            allEvents.push(...moved.events);
          }

          // Invariante: conservação exacta de peças (4 por jogador)
          for (const p of state.players) {
            expect(p.pieces).toHaveLength(4);
          }
        }

        expect(state.turnPhase).toBe('FINISHED');
        expect(state.result?.winnerUserId).toBeTruthy();

        // Replay determinístico deve reproduzir exactamente o mesmo estado final
        const replayed = engine.replayEvents(input, allEvents, cfg);
        expect(replayed).toEqual(state);
      }
    });
  });

  describe('4. Endpoint REST /api/v1/engine/status', () => {
    let app: INestApplication;

    beforeAll(async () => {
      process.env.NODE_ENV = 'test';
      const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).compile();
      app = moduleRef.createNestApplication();
      app.setGlobalPrefix('api/v1');
      await app.init();
    });

    afterAll(async () => {
      await app.close();
    });

    it('expõe topologia aprovada e marca regras tradicionais como PENDING_PO_APPROVAL', async () => {
      const res = await request(app.getHttpServer()).get('/api/v1/engine/status').expect(200);
      expect(res.body.boardSpec.orientation).toBe('ORIGINAL_IMAGE_CCW');
      expect(res.body.boardSpec.perimeterTrackLength).toBe(80);
      expect(res.body.rulesApprovalStatus).toBe('PENDING_PO_APPROVAL');
      expect(res.body.pendingRuleIds).toContain('R-07');
      expect(res.body.pendingRuleIds).toContain('R-10');
    });
  });
});
