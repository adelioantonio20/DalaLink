import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { normalizeAngolaPhone } from '../src/auth/phone.validator';
import { loadAppConfig } from '../src/config/app.config';
import { BOARD_SPEC, PHASE2_ENGINE_CONTRACT } from '../src/game-engine/board-topology';

describe('Não Te Errites — Fase 2 (Fundação Técnica Backend)', () => {
  let app: INestApplication;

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
    await app.init();
  });

  afterAll(async () => {
    await app.close();
  });

  it('bloqueia estritamente a activação do módulo financeiro no MVP (ADR-005)', () => {
    process.env.FEATURE_FINANCIAL_MODULE_ENABLED = 'true';
    expect(() => loadAppConfig()).toThrow(/componente financeira/i);
    delete process.env.FEATURE_FINANCIAL_MODULE_ENABLED;
    expect(loadAppConfig().financialModuleEnabled).toBe(false);
  });

  it('carrega a especificação oficial aprovada do tabuleiro de 80 casas anti-horário sem inventar regras', () => {
    expect(BOARD_SPEC.status).toBe('APPROVED_BY_PO');
    expect(BOARD_SPEC.orientation.approvedMode).toBe('ORIGINAL_IMAGE_CCW');
    expect(BOARD_SPEC.metrics.perimeterTrackLength).toBe(80);
    expect(BOARD_SPEC.metrics.corridorLengthPerPlayer).toBe(9);
    expect(BOARD_SPEC.metrics.totalPieces).toBe(16);
    expect(PHASE2_ENGINE_CONTRACT.rulesApprovedByPo).toBe(false);
  });

  it('normaliza e valida números de telefone angolanos (+244)', () => {
    expect(normalizeAngolaPhone('923 456 789')).toBe('+244923456789');
    expect(normalizeAngolaPhone('+244 923-456-789')).toBe('+244923456789');
    expect(() => normalizeAngolaPhone('+351912345678')).toThrow();
    expect(() => normalizeAngolaPhone('12345')).toThrow();
  });

  it('responde em /api/v1/health/live e /api/v1/health/ready com conformidade MVP', async () => {
    const liveRes = await request(app.getHttpServer()).get('/api/v1/health/live').expect(200);
    expect(liveRes.body.status).toBe('ok');

    const readyRes = await request(app.getHttpServer()).get('/api/v1/health/ready').expect(200);
    expect(readyRes.body.financialModuleEnabled).toBe(false);
    expect(readyRes.body.boardOrientation).toBe('ORIGINAL_IMAGE_CCW');
  });

  it('executa fluxo completo de Autenticação OTP (+244), Perfil, Refresh e Logout', async () => {
    const otpReq = await request(app.getHttpServer())
      .post('/api/v1/auth/otp/request')
      .send({ phone: '923 111 222' })
      .expect(201);

    expect(otpReq.body.phoneE164).toBe('+244923111222');
    const code = otpReq.body.devOtpPreview as string;
    expect(code).toHaveLength(6);

    // Código errado deve ser rejeitado
    await request(app.getHttpServer())
      .post('/api/v1/auth/otp/verify')
      .send({ phone: '+244923111222', code: '000000' })
      .expect(401);

    // Código correcto cria utilizador e devolve tokens
    const verifyRes = await request(app.getHttpServer())
      .post('/api/v1/auth/otp/verify')
      .send({ phone: '+244923111222', code })
      .expect(201);

    expect(verifyRes.body.isNewUser).toBe(true);
    const { accessToken, refreshToken } = verifyRes.body;

    // Consulta e actualiza perfil
    const meRes = await request(app.getHttpServer())
      .get('/api/v1/users/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .expect(200);
    expect(meRes.body.financialModuleEnabled).toBe(false);

    const patchRes = await request(app.getHttpServer())
      .patch('/api/v1/users/me')
      .set('Authorization', `Bearer ${accessToken}`)
      .send({ username: 'AdelioAO' })
      .expect(200);
    expect(patchRes.body.user.username).toBe('AdelioAO');

    // Rotação de refresh token
    const refreshRes = await request(app.getHttpServer())
      .post('/api/v1/auth/refresh')
      .send({ refreshToken })
      .expect(201);
    const rotatedAccess = refreshRes.body.accessToken as string;

    // Logout revoga a sessão
    await request(app.getHttpServer())
      .post('/api/v1/auth/logout')
      .set('Authorization', `Bearer ${rotatedAccess}`)
      .expect(201);

    await request(app.getHttpServer())
      .get('/api/v1/users/me')
      .set('Authorization', `Bearer ${rotatedAccess}`)
      .expect(401);
  });

  it('gere salas privadas de 2 jogadores (cantos opostos BLUE vs GREEN) e matchmaking P2P', async () => {
    const authUser = async (phone: string): Promise<string> => {
      const r = await request(app.getHttpServer()).post('/api/v1/auth/otp/request').send({ phone }).expect(201);
      const v = await request(app.getHttpServer())
        .post('/api/v1/auth/otp/verify')
        .send({ phone, code: r.body.devOtpPreview })
        .expect(201);
      return v.body.accessToken as string;
    };

    const token1 = await authUser('923000101');
    const token2 = await authUser('923000102');
    const token3 = await authUser('923000103');

    const createRes = await request(app.getHttpServer())
      .post('/api/v1/rooms')
      .set('Authorization', `Bearer ${token1}`)
      .send({ mode: 'TWO_PLAYERS' })
      .expect(201);

    const roomCode = createRes.body.room.roomCode as string;
    expect(createRes.body.room.players[0].color).toBe('BLUE');

    const joinRes = await request(app.getHttpServer())
      .post(`/api/v1/rooms/${roomCode}/join`)
      .set('Authorization', `Bearer ${token2}`)
      .expect(201);
    expect(joinRes.body.room.players[1].color).toBe('GREEN');

    // 3.º jogador rejeitado numa sala de 2J
    await request(app.getHttpServer())
      .post(`/api/v1/rooms/${roomCode}/join`)
      .set('Authorization', `Bearer ${token3}`)
      .expect(409);

    // Ambos prontos -> estado COUNTDOWN
    await request(app.getHttpServer())
      .post(`/api/v1/rooms/${roomCode}/ready`)
      .set('Authorization', `Bearer ${token1}`)
      .send({ ready: true })
      .expect(201);

    const ready2 = await request(app.getHttpServer())
      .post(`/api/v1/rooms/${roomCode}/ready`)
      .set('Authorization', `Bearer ${token2}`)
      .send({ ready: true })
      .expect(201);
    expect(ready2.body.room.status).toBe('COUNTDOWN');

    // Matchmaking fila pública
    await request(app.getHttpServer())
      .post('/api/v1/matchmaking/join')
      .set('Authorization', `Bearer ${token3}`)
      .send({ mode: 'FOUR_PLAYERS' })
      .expect(201);

    const statusRes = await request(app.getHttpServer())
      .get('/api/v1/matchmaking/status')
      .set('Authorization', `Bearer ${token3}`)
      .expect(200);
    expect(statusRes.body.inQueue).toBe(true);
    expect(statusRes.body.ticket.mode).toBe('FOUR_PLAYERS');

    await request(app.getHttpServer())
      .delete('/api/v1/matchmaking/leave')
      .set('Authorization', `Bearer ${token3}`)
      .expect(200);
  });
});
