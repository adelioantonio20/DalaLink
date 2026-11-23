import { BadRequestException, ConflictException, ForbiddenException } from '@nestjs/common';
import { BOARD_SPEC } from './board-topology';
import {
  FOUR_PLAYER_CCW_SEAT_ORDER,
  GOAL_PROGRESS,
  STEPS_TO_OWN_FICHA,
  isSafeTrackCell,
  progressToTrackIndex,
  progressToZone,
} from './path-calculator';
import { DiceRng, SequenceTestRng } from './rng';
import { RuleSetConfig } from './rules.config';
import {
  CreateGameInput,
  GameEvent,
  GameResult,
  GameState,
  LegalMove,
  PieceState,
  PlayerState,
} from './types';

export interface EngineTransitionResult {
  state: GameState;
  events: GameEvent[];
}

function cloneState(state: GameState): GameState {
  return JSON.parse(JSON.stringify(state)) as GameState;
}

function nowIso(): string {
  return new Date().toISOString();
}

function getOpponentPiecesAtTrack(
  state: GameState,
  actorUserId: string,
  trackIndex: number,
): Array<{ player: PlayerState; piece: PieceState }> {
  const hits: Array<{ player: PlayerState; piece: PieceState }> = [];
  for (const player of state.players) {
    if (player.userId === actorUserId || player.status !== 'ACTIVE') continue;
    for (const piece of player.pieces) {
      if (piece.zone === 'PERIMETER' && piece.trackIndex === trackIndex) {
        hits.push({ player, piece });
      }
    }
  }
  return hits;
}

function hasOpponentBarrierAtTrack(
  state: GameState,
  actorUserId: string,
  trackIndex: number,
): boolean {
  const counts = new Map<string, number>();
  for (const hit of getOpponentPiecesAtTrack(state, actorUserId, trackIndex)) {
    const next = (counts.get(hit.player.userId) ?? 0) + 1;
    if (next >= 2) return true;
    counts.set(hit.player.userId, next);
  }
  return false;
}

function canCaptureAtTrack(
  state: GameState,
  actorUserId: string,
  trackIndex: number,
  config: RuleSetConfig,
): boolean {
  if (!config.captureEnabled) return false;
  if (isSafeTrackCell(trackIndex, config.safeCellPolicy)) return false;

  const opponents = getOpponentPiecesAtTrack(state, actorUserId, trackIndex);
  if (opponents.length === 0) return false;

  if (config.stackingPolicy === 'PROTECTED_PAIR' || config.stackingPolicy === 'IMPENETRABLE_BARRIER') {
    if (hasOpponentBarrierAtTrack(state, actorUserId, trackIndex)) {
      return false;
    }
  }
  return true;
}

function computeLegalMovesForPlayer(
  state: GameState,
  player: PlayerState,
  diceValue: number,
  config: RuleSetConfig,
): LegalMove[] {
  const moves: LegalMove[] = [];

  for (const piece of player.pieces) {
    if (piece.zone === 'GOAL') continue;

    if (piece.zone === 'BASE') {
      if (!config.baseExitRollValues.includes(diceValue)) continue;
      const startTrack = progressToTrackIndex(player.color, 0)!;
      if (
        config.stackingPolicy === 'IMPENETRABLE_BARRIER' &&
        hasOpponentBarrierAtTrack(state, player.userId, startTrack)
      ) {
        continue;
      }
      moves.push({
        pieceIndex: piece.pieceIndex,
        fromZone: 'BASE',
        fromProgress: -1,
        toZone: 'PERIMETER',
        toProgress: 0,
        toTrackIndex: startTrack,
        wouldCapture: canCaptureAtTrack(state, player.userId, startTrack, config),
      });
      continue;
    }

    let targetProgress = piece.progress + diceValue;

    // Restrição configurável: exigir captura prévia antes de entrar no corredor final (passo > 75)
    if (config.requireCaptureBeforeCorridor && targetProgress > STEPS_TO_OWN_FICHA && player.capturesCount === 0) {
      continue;
    }

    // Política configurável de entrada na META (passo 85)
    if (targetProgress > GOAL_PROGRESS) {
      if (config.overshootPolicy === 'BLOCK_MOVE') {
        continue;
      }
      const overshoot = targetProgress - GOAL_PROGRESS;
      targetProgress = GOAL_PROGRESS - overshoot;
      if (targetProgress < STEPS_TO_OWN_FICHA + 1) {
        continue;
      }
    }

    // Política configurável de barreira intransponível no percurso principal
    if (config.stackingPolicy === 'IMPENETRABLE_BARRIER' && piece.zone === 'PERIMETER') {
      let blocked = false;
      const maxPerimeterStep = Math.min(targetProgress, STEPS_TO_OWN_FICHA);
      for (let step = piece.progress + 1; step <= maxPerimeterStep; step++) {
        const idx = progressToTrackIndex(player.color, step)!;
        if (hasOpponentBarrierAtTrack(state, player.userId, idx)) {
          blocked = true;
          break;
        }
      }
      if (blocked) continue;
    }

    const toZone = progressToZone(targetProgress);
    const toTrackIndex = toZone === 'PERIMETER' ? progressToTrackIndex(player.color, targetProgress) : null;
    const wouldCapture =
      toTrackIndex !== null ? canCaptureAtTrack(state, player.userId, toTrackIndex, config) : false;

    moves.push({
      pieceIndex: piece.pieceIndex,
      fromZone: piece.zone,
      fromProgress: piece.progress,
      toZone,
      toProgress: targetProgress,
      toTrackIndex,
      wouldCapture,
    });
  }

  if (config.captureMandatory) {
    const captureMoves = moves.filter((m) => m.wouldCapture);
    if (captureMoves.length > 0) {
      return captureMoves;
    }
  }

  return moves;
}

function findNextActiveTurnIndex(state: GameState, fromIndex: number): number {
  const total = state.players.length;
  for (let offset = 1; offset <= total; offset++) {
    const idx = (fromIndex + offset) % total;
    if (state.players[idx].status === 'ACTIVE') {
      return idx;
    }
  }
  return fromIndex;
}

function buildPlacements(state: GameState): GameResult['placements'] {
  const ranked = [...state.players].sort((a, b) => {
    if (a.finishRank !== null && b.finishRank !== null) return a.finishRank - b.finishRank;
    if (a.finishRank !== null) return -1;
    if (b.finishRank !== null) return 1;
    if (a.status === 'FORFEITED' && b.status !== 'FORFEITED') return 1;
    if (b.status === 'FORFEITED' && a.status !== 'FORFEITED') return -1;

    const aGoal = a.pieces.filter((p) => p.zone === 'GOAL').length;
    const bGoal = b.pieces.filter((p) => p.zone === 'GOAL').length;
    if (aGoal !== bGoal) return bGoal - aGoal;

    const aProg = a.pieces.reduce((sum, p) => sum + Math.max(0, p.progress), 0);
    const bProg = b.pieces.reduce((sum, p) => sum + Math.max(0, p.progress), 0);
    return bProg - aProg;
  });

  return ranked.map((p, i) => ({
    rank: i + 1,
    userId: p.userId,
    color: p.color,
    piecesInGoal: p.pieces.filter((pc) => pc.zone === 'GOAL').length,
    totalProgress: p.pieces.reduce((sum, pc) => sum + Math.max(0, pc.progress), 0),
  }));
}

export class GameEngine {
  createGame(input: CreateGameInput, config: RuleSetConfig): EngineTransitionResult {
    const expectedCount = input.mode === 'TWO_PLAYERS' ? 2 : 4;
    if (input.players.length !== expectedCount) {
      throw new BadRequestException({
        code: 'INVALID_PLAYER_COUNT',
        message: `Modalidade ${input.mode} exige exactamente ${expectedCount} jogadores.`,
      });
    }

    const seatPalette =
      input.mode === 'TWO_PLAYERS' ? BOARD_SPEC.twoPlayerOpposingSeats : FOUR_PLAYER_CCW_SEAT_ORDER;

    const players: PlayerState[] = input.players.map((p, seatIndex) => ({
      userId: p.userId,
      username: p.username,
      seatIndex,
      color: seatPalette[seatIndex],
      status: 'ACTIVE',
      capturesCount: 0,
      finishRank: null,
      pieces: Array.from({ length: BOARD_SPEC.metrics.piecesPerPlayer }, (_, pieceIndex) => ({
        pieceIndex,
        zone: 'BASE',
        progress: -1,
        trackIndex: null,
      })),
    }));

    const state: GameState = {
      gameId: input.gameId,
      mode: input.mode,
      rulesVersion: config.rulesVersion,
      rulesApprovedByPo: config.approvalStatus === 'APPROVED_BY_PO',
      seq: 1,
      turnIndex: 0,
      turnPhase: 'AWAITING_ROLL',
      lastDiceValue: null,
      consecutiveBonusRolls: 0,
      legalMoves: [],
      players,
      result: null,
    };

    const event: GameEvent = {
      seq: 1,
      type: 'GAME_STARTED',
      actorUserId: null,
      timestampUtc: nowIso(),
      payload: {
        mode: input.mode,
        rulesVersion: config.rulesVersion,
        rulesApprovedByPo: state.rulesApprovedByPo,
        boardOrientation: BOARD_SPEC.orientation.approvedMode,
        players: players.map((p) => ({ userId: p.userId, color: p.color, seatIndex: p.seatIndex })),
      },
    };

    return { state, events: [event] };
  }

  rollDice(
    currentState: GameState,
    actorUserId: string,
    expectedSeq: number,
    rng: DiceRng,
    config: RuleSetConfig,
  ): EngineTransitionResult {
    this.assertTurnAndSequence(currentState, actorUserId, expectedSeq, 'AWAITING_ROLL');

    const state = cloneState(currentState);
    const events: GameEvent[] = [];
    const actor = state.players[state.turnIndex];

    let diceTotal = 0;
    const rawRolls: number[] = [];
    for (let i = 0; i < config.diceCount; i++) {
      const r = rng.roll(config.diceSides);
      rawRolls.push(r);
      diceTotal += r;
    }

    state.seq += 1;
    state.lastDiceValue = diceTotal;

    const isBonusValue = config.extraTurnOnRollValues.includes(diceTotal);
    const nextConsecutive = isBonusValue ? state.consecutiveBonusRolls + 1 : 0;

    events.push({
      seq: state.seq,
      type: 'DICE_ROLLED',
      actorUserId,
      timestampUtc: nowIso(),
      payload: {
        diceValue: diceTotal,
        rawRolls,
        color: actor.color,
      },
    });

    // Penalização configurável por excesso de lançamentos bónus consecutivos (ex.: 3x seis)
    if (
      isBonusValue &&
      config.consecutiveRollPenalty === 'LOSE_TURN' &&
      nextConsecutive >= config.maxConsecutiveBonusRolls
    ) {
      state.seq += 1;
      state.consecutiveBonusRolls = 0;
      state.legalMoves = [];
      state.turnPhase = 'AWAITING_ROLL';
      state.turnIndex = findNextActiveTurnIndex(state, state.turnIndex);

      events.push({
        seq: state.seq,
        type: 'CONSECUTIVE_ROLL_PENALTY',
        actorUserId,
        timestampUtc: nowIso(),
        payload: {
          diceValue: diceTotal,
          maxConsecutiveBonusRolls: config.maxConsecutiveBonusRolls,
          nextTurnUserId: state.players[state.turnIndex].userId,
        },
      });

      return { state, events };
    }

    state.consecutiveBonusRolls = nextConsecutive;
    const legalMoves = computeLegalMovesForPlayer(state, actor, diceTotal, config);

    if (legalMoves.length === 0) {
      state.seq += 1;
      state.legalMoves = [];
      state.consecutiveBonusRolls = 0;
      state.turnPhase = 'AWAITING_ROLL';
      state.turnIndex = findNextActiveTurnIndex(state, state.turnIndex);

      events.push({
        seq: state.seq,
        type: 'TURN_PASSED',
        actorUserId,
        timestampUtc: nowIso(),
        payload: {
          reason: 'NO_LEGAL_MOVES',
          diceValue: diceTotal,
          nextTurnUserId: state.players[state.turnIndex].userId,
        },
      });

      return { state, events };
    }

    state.legalMoves = legalMoves;
    state.turnPhase = 'AWAITING_MOVE';
    return { state, events };
  }

  applyMove(
    currentState: GameState,
    actorUserId: string,
    pieceIndex: number,
    expectedSeq: number,
    config: RuleSetConfig,
  ): EngineTransitionResult {
    this.assertTurnAndSequence(currentState, actorUserId, expectedSeq, 'AWAITING_MOVE');

    const chosen = currentState.legalMoves.find((m) => m.pieceIndex === pieceIndex);
    if (!chosen) {
      throw new BadRequestException({
        code: 'ILLEGAL_MOVE',
        message: 'Movimento rejeitado pelo servidor: peça não elegível neste turno.',
      });
    }

    const state = cloneState(currentState);
    const events: GameEvent[] = [];
    const actor = state.players[state.turnIndex];
    const piece = actor.pieces[pieceIndex];
    const diceValue = state.lastDiceValue!;

    piece.zone = chosen.toZone;
    piece.progress = chosen.toProgress;
    piece.trackIndex = chosen.toTrackIndex;

    state.seq += 1;
    events.push({
      seq: state.seq,
      type: 'PIECE_MOVED',
      actorUserId,
      timestampUtc: nowIso(),
      payload: {
        pieceIndex,
        diceValue,
        fromZone: chosen.fromZone,
        fromProgress: chosen.fromProgress,
        toZone: chosen.toZone,
        toProgress: chosen.toProgress,
        toTrackIndex: chosen.toTrackIndex,
      },
    });

    // Captura configurável («Erritar / Comer»)
    let capturedAny = false;
    if (
      chosen.toZone === 'PERIMETER' &&
      chosen.toTrackIndex !== null &&
      canCaptureAtTrack(state, actor.userId, chosen.toTrackIndex, config)
    ) {
      const victims = getOpponentPiecesAtTrack(state, actor.userId, chosen.toTrackIndex);
      for (const victim of victims) {
        victim.piece.zone = 'BASE';
        victim.piece.progress = -1;
        victim.piece.trackIndex = null;
        actor.capturesCount += 1;
        capturedAny = true;

        state.seq += 1;
        events.push({
          seq: state.seq,
          type: 'PIECE_CAPTURED',
          actorUserId,
          timestampUtc: nowIso(),
          payload: {
            trackIndex: chosen.toTrackIndex,
            capturedUserId: victim.player.userId,
            capturedColor: victim.player.color,
            capturedPieceIndex: victim.piece.pieceIndex,
          },
        });
      }
    }

    // Condição de vitória configurável
    const piecesInGoal = actor.pieces.filter((p) => p.zone === 'GOAL').length;
    const reachedGoalThisMove = chosen.toZone === 'GOAL';

    if (piecesInGoal >= config.piecesRequiredToWin) {
      const finishedCount = state.players.filter((p) => p.finishRank !== null).length;
      actor.status = 'FINISHED';
      actor.finishRank = finishedCount + 1;

      const remainingActive = state.players.filter((p) => p.status === 'ACTIVE');
      const shouldEndGame =
        config.finishMode === 'FIRST_WINNER_ENDS_GAME' || remainingActive.length <= 1;

      if (shouldEndGame) {
        const placements = buildPlacements(state);
        state.turnPhase = 'FINISHED';
        state.legalMoves = [];
        state.result = {
          winnerUserId: placements[0]?.userId ?? actor.userId,
          endReason: 'NORMAL_WIN',
          placements,
        };

        state.seq += 1;
        events.push({
          seq: state.seq,
          type: 'GAME_FINISHED',
          actorUserId,
          timestampUtc: nowIso(),
          payload: {
            winnerUserId: state.result.winnerUserId,
            endReason: state.result.endReason,
            placements,
          },
        });

        return { state, events };
      }
    }

    // Regra configurável de jogada extra
    const earnsExtraTurn =
      actor.status === 'ACTIVE' &&
      (config.extraTurnOnRollValues.includes(diceValue) ||
        (capturedAny && config.extraTurnOnCapture) ||
        (reachedGoalThisMove && config.extraTurnOnGoal));

    state.legalMoves = [];
    state.turnPhase = 'AWAITING_ROLL';

    if (!earnsExtraTurn) {
      state.consecutiveBonusRolls = 0;
      state.turnIndex = findNextActiveTurnIndex(state, state.turnIndex);
    }

    return { state, events };
  }

  resignPlayer(
    currentState: GameState,
    actorUserId: string,
    expectedSeq: number,
    config: RuleSetConfig,
  ): EngineTransitionResult {
    if (currentState.turnPhase === 'FINISHED') {
      throw new ConflictException({ code: 'GAME_ALREADY_FINISHED', message: 'A partida já terminou.' });
    }
    if (currentState.seq !== expectedSeq) {
      throw new ConflictException({
        code: 'SEQUENCE_MISMATCH',
        message: `Sequência desactualizada (esperado ${currentState.seq}, recebido ${expectedSeq}).`,
      });
    }

    const state = cloneState(currentState);
    const playerIdx = state.players.findIndex((p) => p.userId === actorUserId);
    if (playerIdx === -1) {
      throw new ForbiddenException({ code: 'NOT_A_PLAYER', message: 'Utilizador não participa nesta partida.' });
    }

    const player = state.players[playerIdx];
    player.status = 'FORFEITED';
    for (const pc of player.pieces) {
      pc.zone = 'BASE';
      pc.progress = -1;
      pc.trackIndex = null;
    }

    const events: GameEvent[] = [];
    state.seq += 1;
    events.push({
      seq: state.seq,
      type: 'PLAYER_RESIGNED',
      actorUserId,
      timestampUtc: nowIso(),
      payload: { color: player.color },
    });

    const activePlayers = state.players.filter((p) => p.status === 'ACTIVE');
    if (activePlayers.length <= 1) {
      const placements = buildPlacements(state);
      state.turnPhase = 'FINISHED';
      state.legalMoves = [];
      state.result = {
        winnerUserId: activePlayers[0]?.userId ?? placements[0]?.userId ?? null,
        endReason: 'FORFEIT',
        placements,
      };
      state.seq += 1;
      events.push({
        seq: state.seq,
        type: 'GAME_FINISHED',
        actorUserId: state.result.winnerUserId,
        timestampUtc: nowIso(),
        payload: {
          winnerUserId: state.result.winnerUserId,
          endReason: 'FORFEIT',
          placements,
        },
      });
      return { state, events };
    }

    if (state.turnIndex === playerIdx) {
      state.turnPhase = 'AWAITING_ROLL';
      state.legalMoves = [];
      state.consecutiveBonusRolls = 0;
      state.turnIndex = findNextActiveTurnIndex(state, playerIdx);
    }

    void config;
    return { state, events };
  }

  /**
   * Reconstrução determinística de auditoria (PRD Secção 8 / GAME_RULES.md):
   * Dado o estado inicial e a lista de eventos gravados em game_events, reproduz o estado exacto.
   */
  replayEvents(
    initialInput: CreateGameInput,
    recordedEvents: readonly GameEvent[],
    config: RuleSetConfig,
  ): GameState {
    let { state } = this.createGame(initialInput, config);

    for (const ev of recordedEvents) {
      if (ev.type === 'GAME_STARTED') continue;
      if (ev.type === 'DICE_ROLLED' && ev.actorUserId) {
        const rawRolls = (ev.payload.rawRolls as number[]) ?? [Number(ev.payload.diceValue)];
        const rng = new SequenceTestRng(rawRolls);
        ({ state } = this.rollDice(state, ev.actorUserId, state.seq, rng, config));
      } else if (ev.type === 'PIECE_MOVED' && ev.actorUserId) {
        const pieceIndex = Number(ev.payload.pieceIndex);
        ({ state } = this.applyMove(state, ev.actorUserId, pieceIndex, state.seq, config));
      } else if (ev.type === 'PLAYER_RESIGNED' && ev.actorUserId) {
        ({ state } = this.resignPlayer(state, ev.actorUserId, state.seq, config));
      }
    }

    return state;
  }

  private assertTurnAndSequence(
    state: GameState,
    actorUserId: string,
    expectedSeq: number,
    expectedPhase: 'AWAITING_ROLL' | 'AWAITING_MOVE',
  ): void {
    if (state.turnPhase === 'FINISHED') {
      throw new ConflictException({ code: 'GAME_ALREADY_FINISHED', message: 'A partida já terminou.' });
    }
    if (state.seq !== expectedSeq) {
      throw new ConflictException({
        code: 'SEQUENCE_MISMATCH',
        message: `Sequência inválida (servidor=${state.seq}, cliente=${expectedSeq}). Sincronize o estado.`,
      });
    }
    const activePlayer = state.players[state.turnIndex];
    if (!activePlayer || activePlayer.userId !== actorUserId) {
      throw new ForbiddenException({
        code: 'NOT_YOUR_TURN',
        message: 'Ação rejeitada: não é o seu turno.',
      });
    }
    if (state.turnPhase !== expectedPhase) {
      throw new BadRequestException({
        code: 'INVALID_TURN_PHASE',
        message: `Fase de turno inválida (actual=${state.turnPhase}, esperada=${expectedPhase}).`,
      });
    }
  }
}
