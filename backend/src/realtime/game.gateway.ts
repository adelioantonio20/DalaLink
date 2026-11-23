import { HttpException, Logger } from '@nestjs/common';
import {
  ConnectedSocket,
  MessageBody,
  OnGatewayConnection,
  OnGatewayDisconnect,
  SubscribeMessage,
  WebSocketGateway,
  WebSocketServer,
} from '@nestjs/websockets';
import { Server, Socket } from 'socket.io';
import { AuthService } from '../auth/auth.service';
import { TokenService } from '../auth/token.service';
import { GameRuntimeService } from '../game-runtime/game-runtime.service';
import { RoomsService } from '../rooms/rooms.service';

const ALLOWED_REACTIONS = new Set([
  'NAO_TE_ERRITES',
  'BOA_JOGADA',
  'CALMA',
  'QUASE',
  'CLAP',
  'FIRE',
]);

@WebSocketGateway({
  namespace: '/ws/game',
  cors: { origin: false },
})
export class GameGateway implements OnGatewayConnection, OnGatewayDisconnect {
  private readonly logger = new Logger(GameGateway.name);
  private readonly lastReactionMsByUser = new Map<string, number>();

  @WebSocketServer()
  server!: Server;

  constructor(
    private readonly tokenService: TokenService,
    private readonly authService: AuthService,
    private readonly roomsService: RoomsService,
    private readonly runtimeService: GameRuntimeService,
  ) {}

  handleConnection(client: Socket): void {
    try {
      const token = client.handshake.auth?.token;
      if (typeof token !== 'string' || !token) {
        client.disconnect(true);
        return;
      }
      const payload = this.tokenService.verifyAccessToken(token);
      if (!this.authService.isSessionActive(payload.sid)) {
        client.disconnect(true);
        return;
      }
      client.data.userId = payload.sub;
      this.logger.log(`Socket autenticado conectado: ${client.id}`);
    } catch {
      client.disconnect(true);
    }
  }

  handleDisconnect(client: Socket): void {
    const userId = client.data.userId as string | undefined;
    const activeGameId = client.data.gameId as string | undefined;

    if (userId && activeGameId) {
      const res = this.runtimeService.handleDisconnect(activeGameId, userId);
      if (res) {
        this.server.to(`game:${activeGameId}`).emit('game:player_disconnected', {
          gameId: activeGameId,
          playerId: userId,
          reconnectDeadlineUtc: res.reconnectDeadlineUtc,
        });
      }
    }
    this.logger.log(`Socket desconectado: ${client.id}`);
  }

  @SubscribeMessage('ping')
  handlePing(@ConnectedSocket() _client: Socket, @MessageBody() payload: { clientTs?: number }) {
    return {
      event: 'pong',
      data: {
        clientTs: payload?.clientTs ?? null,
        serverTs: Date.now(),
      },
    };
  }

  @SubscribeMessage('room:join')
  async handleRoomJoin(
    @ConnectedSocket() client: Socket,
    @MessageBody() payload: { roomId?: string; roomCode?: string },
  ) {
    try {
      const userId = this.requireUserId(client);
      const room = payload?.roomId
        ? this.roomsService.getRoomById(payload.roomId)
        : this.roomsService.getRoomByCode(payload?.roomCode ?? '');

      if (!room.players.some((p) => p.userId === userId)) {
        return this.emitError(client, 'NOT_IN_ROOM', 'Utilizador não pertence a esta sala.');
      }

      await client.join(`room:${room.id}`);
      client.data.roomId = room.id;

      this.server.to(`room:${room.id}`).emit('room:state', { room });

      if (room.activeGameId) {
        await client.join(`game:${room.activeGameId}`);
        client.data.gameId = room.activeGameId;
        const session = this.runtimeService.handleReconnect(room.activeGameId, userId);
        client.emit('game:state_snapshot', this.runtimeService.buildSnapshot(session));
        client.to(`game:${room.activeGameId}`).emit('game:player_reconnected', {
          gameId: room.activeGameId,
          playerId: userId,
        });
      }
    } catch (err) {
      this.handleException(client, err);
    }
  }

  @SubscribeMessage('room:ready')
  async handleRoomReady(
    @ConnectedSocket() client: Socket,
    @MessageBody() payload: { roomId: string; ready: boolean },
  ) {
    try {
      const userId = this.requireUserId(client);
      const room = this.roomsService.setReadyById(payload.roomId, userId, Boolean(payload.ready));
      this.server.to(`room:${room.id}`).emit('room:state', { room });

      if (room.status === 'COUNTDOWN') {
        this.server.to(`room:${room.id}`).emit('room:countdown', {
          roomId: room.id,
          secondsRemaining: 0,
          serverTimeUtc: new Date().toISOString(),
        });

        const { session } = this.runtimeService.startGameForRoom(room);
        const sockets = await this.server.in(`room:${room.id}`).fetchSockets();
        for (const s of sockets) {
          s.join(`game:${session.gameId}`);
          s.data.gameId = session.gameId;
        }

        this.server.to(`game:${session.gameId}`).emit('game:started', this.runtimeService.buildSnapshot(session));
      }
    } catch (err) {
      this.handleException(client, err);
    }
  }

  @SubscribeMessage('game:roll_dice')
  handleRollDice(
    @ConnectedSocket() client: Socket,
    @MessageBody() payload: { gameId: string; expectedSeq: number },
  ) {
    try {
      const userId = this.requireUserId(client);
      const { session, events } = this.runtimeService.rollDice(
        payload.gameId,
        userId,
        Number(payload.expectedSeq),
      );

      const diceEvent = events.find((e) => e.type === 'DICE_ROLLED');
      const autoPassed = events.some((e) => e.type === 'TURN_PASSED' || e.type === 'CONSECUTIVE_ROLL_PENALTY');

      this.server.to(`game:${session.gameId}`).emit('game:dice_rolled', {
        gameId: session.gameId,
        seq: session.state.seq,
        playerId: userId,
        diceValue: diceEvent?.payload.diceValue ?? session.state.lastDiceValue,
        legalMoves: session.state.legalMoves,
        autoPassed,
        nextTurnUserId: session.state.players[session.state.turnIndex].userId,
        turnPhase: session.state.turnPhase,
        turnDeadlineUtc: session.turnDeadlineUtc,
        events,
      });
    } catch (err) {
      this.handleException(client, err);
    }
  }

  @SubscribeMessage('game:move_piece')
  handleMovePiece(
    @ConnectedSocket() client: Socket,
    @MessageBody() payload: { gameId: string; pieceIndex: number; expectedSeq: number },
  ) {
    try {
      const userId = this.requireUserId(client);
      const { session, events } = this.runtimeService.applyMove(
        payload.gameId,
        userId,
        Number(payload.pieceIndex),
        Number(payload.expectedSeq),
      );

      this.server.to(`game:${session.gameId}`).emit('game:move_applied', {
        gameId: session.gameId,
        seq: session.state.seq,
        playerId: userId,
        pieceIndex: Number(payload.pieceIndex),
        state: session.state,
        events,
        turnDeadlineUtc: session.turnDeadlineUtc,
      });

      if (session.state.turnPhase === 'FINISHED' && session.state.result) {
        this.server.to(`game:${session.gameId}`).emit('game:finished', {
          gameId: session.gameId,
          seq: session.state.seq,
          result: session.state.result,
        });
      }
    } catch (err) {
      this.handleException(client, err);
    }
  }

  @SubscribeMessage('game:reaction')
  handleReaction(
    @ConnectedSocket() client: Socket,
    @MessageBody() payload: { gameId: string; reactionCode: string },
  ) {
    try {
      const userId = this.requireUserId(client);
      if (!ALLOWED_REACTIONS.has(payload?.reactionCode)) {
        return this.emitError(client, 'INVALID_REACTION', 'Reacção não permitida.');
      }

      const now = Date.now();
      const last = this.lastReactionMsByUser.get(userId) ?? 0;
      if (now - last < 1000) {
        return this.emitError(client, 'REACTION_RATE_LIMITED', 'Aguarde um momento antes de enviar outra reacção.');
      }
      this.lastReactionMsByUser.set(userId, now);

      this.server.to(`game:${payload.gameId}`).emit('game:reaction', {
        gameId: payload.gameId,
        playerId: userId,
        reactionCode: payload.reactionCode,
        timestampUtc: new Date().toISOString(),
      });
    } catch (err) {
      this.handleException(client, err);
    }
  }

  @SubscribeMessage('game:resign')
  handleResign(
    @ConnectedSocket() client: Socket,
    @MessageBody() payload: { gameId: string; expectedSeq: number },
  ) {
    try {
      const userId = this.requireUserId(client);
      const { session, events } = this.runtimeService.resign(
        payload.gameId,
        userId,
        Number(payload.expectedSeq),
      );

      this.server.to(`game:${session.gameId}`).emit('game:player_resigned', {
        gameId: session.gameId,
        playerId: userId,
        seq: session.state.seq,
        state: session.state,
        events,
      });

      if (session.state.turnPhase === 'FINISHED' && session.state.result) {
        this.server.to(`game:${session.gameId}`).emit('game:finished', {
          gameId: session.gameId,
          seq: session.state.seq,
          result: session.state.result,
        });
      }
    } catch (err) {
      this.handleException(client, err);
    }
  }

  @SubscribeMessage('game:sync_request')
  async handleSyncRequest(
    @ConnectedSocket() client: Socket,
    @MessageBody() payload: { gameId: string; lastSeenSeq?: number },
  ) {
    try {
      const userId = this.requireUserId(client);
      const session = this.runtimeService.handleReconnect(payload.gameId, userId);

      await client.join(`game:${session.gameId}`);
      client.data.gameId = session.gameId;

      client.emit('game:state_snapshot', this.runtimeService.buildSnapshot(session));
      client.to(`game:${session.gameId}`).emit('game:player_reconnected', {
        gameId: session.gameId,
        playerId: userId,
      });
    } catch (err) {
      this.handleException(client, err);
    }
  }

  private requireUserId(client: Socket): string {
    const userId = client.data.userId as string | undefined;
    if (!userId) {
      client.disconnect(true);
      throw new Error('Socket não autenticado.');
    }
    return userId;
  }

  private handleException(client: Socket, err: unknown): void {
    if (err instanceof HttpException) {
      const response = err.getResponse() as { code?: string; message?: string };
      this.emitError(
        client,
        response?.code ?? 'GAME_ERROR',
        typeof response?.message === 'string' ? response.message : err.message,
      );
      return;
    }
    this.emitError(client, 'INTERNAL_GAME_ERROR', 'Erro ao processar acção da partida.');
  }

  private emitError(client: Socket, code: string, message: string): void {
    client.emit('game:error', { code, message });
  }
}
