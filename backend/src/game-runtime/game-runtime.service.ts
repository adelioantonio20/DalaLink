import { randomUUID } from 'node:crypto';
import { ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { AuthService } from '../auth/auth.service';
import { GameEngineService } from '../game-engine/game-engine.service';
import { CreateGameInput, GameEvent, GameState } from '../game-engine/types';
import { RoomRecord, RoomsService } from '../rooms/rooms.service';

export type LiveConnectionStatus = 'CONNECTED' | 'DISCONNECTED' | 'ABANDONED';

export interface PlayerConnectionInfo {
  status: LiveConnectionStatus;
  reconnectDeadlineUtc: string | null;
}

export interface LiveGameSession {
  gameId: string;
  roomId: string;
  roomCode: string;
  initialInput: CreateGameInput;
  state: GameState;
  events: GameEvent[];
  connections: Record<string, PlayerConnectionInfo>;
  turnDeadlineUtc: string;
  startedAt: string;
  finishedAt: string | null;
}

export interface MatchHistoryItem {
  gameId: string;
  roomCode: string;
  mode: GameState['mode'];
  winnerUserId: string | null;
  endReason: string;
  placements: NonNullable<GameState['result']>['placements'];
  totalEvents: number;
  startedAt: string;
  finishedAt: string;
}

@Injectable()
export class GameRuntimeService {
  private readonly gamesById = new Map<string, LiveGameSession>();
  private readonly activeGameIdByUser = new Map<string, string>();
  private readonly completedHistory: MatchHistoryItem[] = [];

  constructor(
    private readonly engineService: GameEngineService,
    private readonly roomsService: RoomsService,
    private readonly authService: AuthService,
  ) {}

  startGameForRoom(room: RoomRecord): { session: LiveGameSession; events: GameEvent[] } {
    if (room.activeGameId) {
      const existing = this.gamesById.get(room.activeGameId);
      if (existing) {
        return { session: existing, events: [] };
      }
    }

    const config = this.engineService.getActiveConfig();
    const gameId = randomUUID();
    const initialInput: CreateGameInput = {
      gameId,
      mode: room.mode,
      players: room.players.map((p) => ({ userId: p.userId, username: p.username })),
    };

    const { state, events } = this.engineService.engine.createGame(initialInput, config);
    const now = new Date();
    const turnDeadlineUtc = new Date(now.getTime() + config.turnTimeoutSeconds * 1000).toISOString();

    const connections: Record<string, PlayerConnectionInfo> = {};
    for (const p of state.players) {
      connections[p.userId] = { status: 'CONNECTED', reconnectDeadlineUtc: null };
      this.activeGameIdByUser.set(p.userId, gameId);
    }

    const session: LiveGameSession = {
      gameId,
      roomId: room.id,
      roomCode: room.roomCode,
      initialInput,
      state,
      events: [...events],
      connections,
      turnDeadlineUtc,
      startedAt: now.toISOString(),
      finishedAt: null,
    };

    this.gamesById.set(gameId, session);
    this.roomsService.markInGame(room.id, gameId);

    return { session, events };
  }

  rollDice(gameId: string, userId: string, expectedSeq: number) {
    const session = this.getSessionOrThrow(gameId);
    const config = this.engineService.getActiveConfig();
    const res = this.engineService.engine.rollDice(
      session.state,
      userId,
      expectedSeq,
      this.engineService.serverRng,
      config,
    );

    session.state = res.state;
    session.events.push(...res.events);
    session.turnDeadlineUtc = new Date(Date.now() + config.turnTimeoutSeconds * 1000).toISOString();
    return { session, events: res.events };
  }

  applyMove(gameId: string, userId: string, pieceIndex: number, expectedSeq: number) {
    const session = this.getSessionOrThrow(gameId);
    const config = this.engineService.getActiveConfig();
    const res = this.engineService.engine.applyMove(
      session.state,
      userId,
      pieceIndex,
      expectedSeq,
      config,
    );

    session.state = res.state;
    session.events.push(...res.events);
    session.turnDeadlineUtc = new Date(Date.now() + config.turnTimeoutSeconds * 1000).toISOString();

    if (session.state.turnPhase === 'FINISHED') {
      this.finalizeMatch(session);
    }

    return { session, events: res.events };
  }

  resign(gameId: string, userId: string, expectedSeq: number) {
    const session = this.getSessionOrThrow(gameId);
    const config = this.engineService.getActiveConfig();
    const res = this.engineService.engine.resignPlayer(session.state, userId, expectedSeq, config);

    session.state = res.state;
    session.events.push(...res.events);
    session.turnDeadlineUtc = new Date(Date.now() + config.turnTimeoutSeconds * 1000).toISOString();

    if (session.state.turnPhase === 'FINISHED') {
      this.finalizeMatch(session);
    }

    return { session, events: res.events };
  }

  handleDisconnect(gameId: string, userId: string): { reconnectDeadlineUtc: string } | null {
    const session = this.gamesById.get(gameId);
    if (!session || session.state.turnPhase === 'FINISHED') return null;
    if (!session.connections[userId]) return null;

    const graceMs = this.engineService.getActiveConfig().reconnectGraceSeconds * 1000;
    const reconnectDeadlineUtc = new Date(Date.now() + graceMs).toISOString();
    session.connections[userId] = {
      status: 'DISCONNECTED',
      reconnectDeadlineUtc,
    };
    return { reconnectDeadlineUtc };
  }

  handleReconnect(gameId: string, userId: string): LiveGameSession {
    const session = this.getSessionOrThrow(gameId);
    this.assertParticipant(session, userId);
    session.connections[userId] = {
      status: 'CONNECTED',
      reconnectDeadlineUtc: null,
    };
    return session;
  }

  getActiveGameIdForUser(userId: string): string | null {
    return this.activeGameIdByUser.get(userId) ?? null;
  }

  getSnapshotForUser(gameId: string, userId: string) {
    const session = this.getSessionOrThrow(gameId);
    this.assertParticipant(session, userId);
    return this.buildSnapshot(session);
  }

  buildSnapshot(session: LiveGameSession) {
    return {
      gameId: session.gameId,
      roomId: session.roomId,
      roomCode: session.roomCode,
      state: session.state,
      connections: session.connections,
      turnDeadlineUtc: session.turnDeadlineUtc,
      serverTimeUtc: new Date().toISOString(),
    };
  }

  getGameSummary(gameId: string) {
    const session = this.getSessionOrThrow(gameId);
    return {
      gameId: session.gameId,
      roomId: session.roomId,
      roomCode: session.roomCode,
      mode: session.state.mode,
      rulesVersion: session.state.rulesVersion,
      rulesApprovedByPo: session.state.rulesApprovedByPo,
      status: session.state.turnPhase === 'FINISHED' ? 'COMPLETED' : 'IN_PROGRESS',
      seq: session.state.seq,
      players: session.state.players.map((p) => ({
        userId: p.userId,
        username: p.username,
        color: p.color,
        status: p.status,
      })),
      result: session.state.result,
      startedAt: session.startedAt,
      finishedAt: session.finishedAt,
    };
  }

  getGameEvents(gameId: string): { gameId: string; events: GameEvent[]; initialInput: CreateGameInput } {
    const session = this.getSessionOrThrow(gameId);
    return {
      gameId: session.gameId,
      initialInput: session.initialInput,
      events: session.events,
    };
  }

  getHistoryForUser(userId: string): MatchHistoryItem[] {
    return this.completedHistory.filter((h) => h.placements.some((p) => p.userId === userId));
  }

  getLeaderboard(limit = 50) {
    const users = this.authService
      .listAllUsers()
      .filter((u) => u.status === 'ACTIVE')
      .sort((a, b) => {
        if (b.rankingPoints !== a.rankingPoints) return b.rankingPoints - a.rankingPoints;
        return b.gamesWon - a.gamesWon;
      })
      .slice(0, limit);

    return users.map((u, idx) => ({
      rank: idx + 1,
      userId: u.id,
      username: u.username,
      rankingPoints: u.rankingPoints,
      gamesPlayed: u.gamesPlayed,
      gamesWon: u.gamesWon,
    }));
  }

  listAllGames() {
    return Array.from(this.gamesById.values())
      .sort((a, b) => b.startedAt.localeCompare(a.startedAt))
      .map((session) => this.getGameSummary(session.gameId));
  }

  verifyGameReplay(gameId: string) {
    const session = this.getSessionOrThrow(gameId);
    const config = this.engineService.getActiveConfig();
    const replayed = this.engineService.engine.replayEvents(
      session.initialInput,
      session.events,
      config,
    );
    const replayVerified = JSON.stringify(replayed) === JSON.stringify(session.state);
    return {
      gameId: session.gameId,
      roomCode: session.roomCode,
      mode: session.state.mode,
      rulesVersion: session.state.rulesVersion,
      rulesApprovedByPo: session.state.rulesApprovedByPo,
      replayVerified,
      totalEvents: session.events.length,
      events: session.events,
      state: session.state,
    };
  }

  private finalizeMatch(session: LiveGameSession): void {
    if (session.finishedAt) return;
    session.finishedAt = new Date().toISOString();
    this.roomsService.markFinished(session.roomId);

    const result = session.state.result;
    for (const p of session.state.players) {
      this.activeGameIdByUser.delete(p.userId);
      const won = Boolean(result && result.winnerUserId === p.userId);
      this.authService.recordMatchOutcome(p.userId, won, won ? 25 : -10);
    }

    if (result) {
      this.completedHistory.unshift({
        gameId: session.gameId,
        roomCode: session.roomCode,
        mode: session.state.mode,
        winnerUserId: result.winnerUserId,
        endReason: result.endReason,
        placements: result.placements,
        totalEvents: session.events.length,
        startedAt: session.startedAt,
        finishedAt: session.finishedAt,
      });
    }
  }

  private getSessionOrThrow(gameId: string): LiveGameSession {
    const session = this.gamesById.get(gameId);
    if (!session) {
      throw new NotFoundException({ code: 'GAME_NOT_FOUND', message: 'Partida não encontrada.' });
    }
    return session;
  }

  private assertParticipant(session: LiveGameSession, userId: string): void {
    if (!session.state.players.some((p) => p.userId === userId)) {
      throw new ForbiddenException({
        code: 'NOT_A_GAME_PARTICIPANT',
        message: 'Utilizador não participa nesta partida.',
      });
    }
  }
}
