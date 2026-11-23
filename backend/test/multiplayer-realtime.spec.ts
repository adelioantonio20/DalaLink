import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import { io, Socket } from 'socket.io-client';
import request from 'supertest';
import { AppModule } from '../src/app.module';

function waitForEvent<T = Record<string, unknown>>(socket: Socket, event: string, timeoutMs = 5000): Promise<T> {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error(`Timeout aguardando evento WS: ${event}`)), timeoutMs);
    socket.once(event, (data: T) => {
      clearTimeout(timer);
      resolve(data);
    });
  });
}

describe('Não Te Errites — Fase 4 (Multiplayer P2P, WebSockets e Reconexão)', () => {
  let app: INestApplication;
  let baseUrl: string;

  beforeAll(async () => {
    process.env.NODE_ENV = 'test';
    const moduleRef = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleRef.createNestApplication();
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
      }),
    );
    await app.listen(0);
    const addr = app.getHttpServer().address() as { port: number };
    baseUrl = `http://127.0.0.1:${addr.port}`;
  });

  afterAll(async () => {
    await app.close();
  });

  async function loginPlayer(phone: string, username: string): Promise<{ token: string; userId: string }> {
    const reqRes = await request(baseUrl).post('/api/v1/auth/otp/request').send({ phone }).expect(201);
    const verRes = await request(baseUrl)
      .post('/api/v1/auth/otp/verify')
      .send({ phone, code: reqRes.body.devOtpPreview })
      .expect(201);

    const token = verRes.body.accessToken as string;
    const userId = verRes.body.user.id as string;

    await request(baseUrl)
      .patch('/api/v1/users/me')
      .set('Authorization', `Bearer ${token}`)
      .send({ username })
      .expect(200);

    return { token, userId };
  }

  function connectWs(token: string): Promise<Socket> {
    return new Promise((resolve, reject) => {
      const socket = io(`${baseUrl}/ws/game`, {
        transports: ['websocket'],
        auth: { token },
        reconnection: false,
      });
      socket.once('connect', () => resolve(socket));
      socket.once('connect_error', reject);
    });
  }

  it('emparelha automaticamente 2 jogadores e 4 jogadores no Matchmaking Público P2P', async () => {
    // Matchmaking 2J
    const p1 = await loginPlayer('924100001', 'MM_Dois_1');
    const p2 = await loginPlayer('924100002', 'MM_Dois_2');

    const j1 = await request(baseUrl)
      .post('/api/v1/matchmaking/join')
      .set('Authorization', `Bearer ${p1.token}`)
      .send({ mode: 'TWO_PLAYERS' })
      .expect(201);
    expect(j1.body.matchedRoom).toBeNull();
    expect(j1.body.ticket.status).toBe('SEARCHING');

    const j2 = await request(baseUrl)
      .post('/api/v1/matchmaking/join')
      .set('Authorization', `Bearer ${p2.token}`)
      .send({ mode: 'TWO_PLAYERS' })
      .expect(201);
    expect(j2.body.matchedRoom).toBeTruthy();
    expect(j2.body.matchedRoom.visibility).toBe('PUBLIC');
    expect(j2.body.matchedRoom.players.map((p: { color: string }) => p.color)).toEqual(['BLUE', 'GREEN']);

    // Matchmaking 4J (ordem anti-horária BLUE -> PURPLE -> GREEN -> RED)
    const f1 = await loginPlayer('924200001', 'MM_Quatro_1');
    const f2 = await loginPlayer('924200002', 'MM_Quatro_2');
    const f3 = await loginPlayer('924200003', 'MM_Quatro_3');
    const f4 = await loginPlayer('924200004', 'MM_Quatro_4');

    for (const p of [f1, f2, f3]) {
      const r = await request(baseUrl)
        .post('/api/v1/matchmaking/join')
        .set('Authorization', `Bearer ${p.token}`)
        .send({ mode: 'FOUR_PLAYERS' })
        .expect(201);
      expect(r.body.matchedRoom).toBeNull();
    }

    const r4 = await request(baseUrl)
      .post('/api/v1/matchmaking/join')
      .set('Authorization', `Bearer ${f4.token}`)
      .send({ mode: 'FOUR_PLAYERS' })
      .expect(201);
    expect(r4.body.matchedRoom).toBeTruthy();
    expect(r4.body.matchedRoom.players.map((p: { color: string }) => p.color)).toEqual([
      'BLUE',
      'PURPLE',
      'GREEN',
      'RED',
    ]);
  });

  it('sincroniza partida em tempo real via WebSockets, valida anti-batota, reconexão (RF10), histórico e ranking', async () => {
    const p1 = await loginPlayer('924300001', 'AdelioWS');
    const p2 = await loginPlayer('924300002', 'NadiaWS');

    // Criar e entrar em sala privada 2J
    const roomRes = await request(baseUrl)
      .post('/api/v1/rooms')
      .set('Authorization', `Bearer ${p1.token}`)
      .send({ mode: 'TWO_PLAYERS' })
      .expect(201);
    const roomId = roomRes.body.room.id as string;
    const roomCode = roomRes.body.room.roomCode as string;

    await request(baseUrl)
      .post(`/api/v1/rooms/${roomCode}/join`)
      .set('Authorization', `Bearer ${p2.token}`)
      .expect(201);

    const s1 = await connectWs(p1.token);
    const s2 = await connectWs(p2.token);
    let s2Reconnected: Socket | null = null;

    try {
      // Ambos entram na sala WS
      const p1RoomState = waitForEvent(s1, 'room:state');
      s1.emit('room:join', { roomId });
      await p1RoomState;

      const p2RoomState = waitForEvent(s2, 'room:state');
      s2.emit('room:join', { roomId });
      await p2RoomState;

      // Ambos marcam ready -> servidor inicia partida e envia game:started
      const started1P = waitForEvent<{ gameId: string; state: { seq: number; turnIndex: number } }>(s1, 'game:started');
      const started2P = waitForEvent<{ gameId: string; state: { seq: number; turnIndex: number } }>(s2, 'game:started');

      s1.emit('room:ready', { roomId, ready: true });
      s2.emit('room:ready', { roomId, ready: true });

      const [started1, started2] = await Promise.all([started1P, started2P]);
      expect(started1.gameId).toBe(started2.gameId);
      const gameId = started1.gameId;
      let currentSeq = started1.state.seq;

      // /users/me devolve activeGameId para recuperação de sessão
      const meRes = await request(baseUrl)
        .get('/api/v1/users/me')
        .set('Authorization', `Bearer ${p1.token}`)
        .expect(200);
      expect(meRes.body.activeGameId).toBe(gameId);

      // Anti-batota WS: p2 tenta lançar dado no turno de p1 -> recebe game:error
      const errP = waitForEvent<{ code: string }>(s2, 'game:error');
      s2.emit('game:roll_dice', { gameId, expectedSeq: currentSeq });
      const err = await errP;
      expect(err.code).toBe('NOT_YOUR_TURN');

      // Reacção rápida sincronizada
      const reactP = waitForEvent<{ reactionCode: string; playerId: string }>(s2, 'game:reaction');
      s1.emit('game:reaction', { gameId, reactionCode: 'NAO_TE_ERRITES' });
      const react = await reactP;
      expect(react.reactionCode).toBe('NAO_TE_ERRITES');
      expect(react.playerId).toBe(p1.userId);

      // Lançamento de dado autoritativo por p1
      const rolledP1 = waitForEvent<{ seq: number; diceValue: number; legalMoves: Array<{ pieceIndex: number }> }>(
        s1,
        'game:dice_rolled',
      );
      const rolledP2 = waitForEvent<{ seq: number; diceValue: number }>(s2, 'game:dice_rolled');
      s1.emit('game:roll_dice', { gameId, expectedSeq: currentSeq });
      const [rolled1, rolled2] = await Promise.all([rolledP1, rolledP2]);
      expect(rolled1.diceValue).toBe(rolled2.diceValue);
      expect(rolled1.diceValue).toBeGreaterThanOrEqual(1);
      expect(rolled1.diceValue).toBeLessThanOrEqual(6);
      currentSeq = rolled1.seq;

      if (rolled1.legalMoves.length > 0) {
        const moveP = waitForEvent<{ seq: number }>(s1, 'game:move_applied');
        s1.emit('game:move_piece', {
          gameId,
          pieceIndex: rolled1.legalMoves[0].pieceIndex,
          expectedSeq: currentSeq,
        });
        const moved = await moveP;
        currentSeq = moved.seq;
      }

      // Teste de Desconexão e Reconexão Automática (RF10)
      const discP = waitForEvent<{ playerId: string; reconnectDeadlineUtc: string }>(
        s1,
        'game:player_disconnected',
      );
      s2.disconnect();
      const disc = await discP;
      expect(disc.playerId).toBe(p2.userId);
      expect(disc.reconnectDeadlineUtc).toBeTruthy();

      // p2 reconecta com novo socket e pede sync_request
      s2Reconnected = await connectWs(p2.token);
      const snapP = waitForEvent<{ gameId: string; state: { seq: number }; connections: Record<string, { status: string }> }>(
        s2Reconnected,
        'game:state_snapshot',
      );
      const reconP = waitForEvent<{ playerId: string }>(s1, 'game:player_reconnected');

      s2Reconnected.emit('game:sync_request', { gameId, lastSeenSeq: 1 });
      const [snap, recon] = await Promise.all([snapP, reconP]);
      expect(snap.gameId).toBe(gameId);
      expect(snap.state.seq).toBe(currentSeq);
      expect(snap.connections[p2.userId].status).toBe('CONNECTED');
      expect(recon.playerId).toBe(p2.userId);

      // Encerramento limpo por desistência de p2 -> p1 vence -> histórico e leaderboard actualizados
      const finP = waitForEvent<{ result: { winnerUserId: string; endReason: string } }>(s1, 'game:finished');
      s2Reconnected.emit('game:resign', { gameId, expectedSeq: currentSeq });
      const fin = await finP;
      expect(fin.result.winnerUserId).toBe(p1.userId);
      expect(fin.result.endReason).toBe('FORFEIT');

      // Verifica histórico, eventos de auditoria e classificação
      const histRes = await request(baseUrl)
        .get('/api/v1/games/history')
        .set('Authorization', `Bearer ${p1.token}`)
        .expect(200);
      expect(histRes.body.history.some((h: { gameId: string }) => h.gameId === gameId)).toBe(true);

      const eventsRes = await request(baseUrl)
        .get(`/api/v1/games/${gameId}/events`)
        .set('Authorization', `Bearer ${p1.token}`)
        .expect(200);
      expect(eventsRes.body.events.length).toBeGreaterThanOrEqual(3);

      const lbRes = await request(baseUrl)
        .get('/api/v1/leaderboard')
        .set('Authorization', `Bearer ${p1.token}`)
        .expect(200);
      expect(lbRes.body.myRank).toBeGreaterThanOrEqual(1);
    } finally {
      s1.disconnect();
      s2.disconnect();
      s2Reconnected?.disconnect();
    }
  });
});
