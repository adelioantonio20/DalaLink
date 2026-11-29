import { INestApplication, ValidationPipe } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { GameRuntimeService } from '../src/game-runtime/game-runtime.service';
import { RoomsService } from '../src/rooms/rooms.service';

describe('Não Te Errites — Fase 5 (Painel Administrativo, RBAC, Denúncias, Auditoria e Replay)', () => {
  let app: INestApplication;
  let roomsService: RoomsService;
  let runtimeService: GameRuntimeService;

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

    roomsService = app.get(RoomsService);
    runtimeService = app.get(GameRuntimeService);
  });

  afterAll(async () => {
    await app.close();
  });

  async function loginPlayer(phone: string): Promise<{ token: string; userId: string }> {
    const reqRes = await request(app.getHttpServer()).post('/api/v1/auth/otp/request').send({ phone }).expect(201);
    const verRes = await request(app.getHttpServer())
      .post('/api/v1/auth/otp/verify')
      .send({ phone, code: reqRes.body.devOtpPreview })
      .expect(201);
    return { token: verRes.body.accessToken as string, userId: verRes.body.user.id as string };
  }

  async function loginAdmin(email: string, password: string): Promise<string> {
    const res = await request(app.getHttpServer())
      .post('/api/v1/admin/auth/login')
      .send({ email, password })
      .expect(201);
    return res.body.accessToken as string;
  }

  it('bloqueia acesso de tokens de jogador comum às rotas /api/v1/admin/*', async () => {
    const player = await loginPlayer('925100001');
    await request(app.getHttpServer())
      .get('/api/v1/admin/metrics/overview')
      .set('Authorization', `Bearer ${player.token}`)
      .expect(401);
  });

  it('aplica RBAC estrito (AUDITOR só consulta; SUPER_ADMIN suspende conta, revoga sessão e grava auditoria)', async () => {
    const targetPlayer = await loginPlayer('925100002');
    const auditorToken = await loginAdmin('auditor@naoteerrites.ao', 'AuditorDev#2026!');
    const superAdminToken = await loginAdmin('admin@naoteerrites.ao', 'AdminDev#2026!');

    // AUDITOR consegue consultar métricas e utilizadores
    const overview = await request(app.getHttpServer())
      .get('/api/v1/admin/metrics/overview')
      .set('Authorization', `Bearer ${auditorToken}`)
      .expect(200);
    expect(overview.body.governance.financialModuleEnabled).toBe(false);
    expect(overview.body.governance.rulesApprovalStatus).toBe('PENDING_PO_APPROVAL');
    expect(overview.body.governance.boardOrientation).toBe('ORIGINAL_IMAGE_CCW');

    // AUDITOR NÃO pode suspender contas -> 403 Forbidden
    await request(app.getHttpServer())
      .patch(`/api/v1/admin/users/${targetPlayer.userId}/status`)
      .set('Authorization', `Bearer ${auditorToken}`)
      .send({ status: 'SUSPENDED', reason: 'Teste RBAC' })
      .expect(403);

    // SUPER_ADMIN suspende a conta -> 200 e sessão do jogador é revogada imediatamente
    const suspendRes = await request(app.getHttpServer())
      .patch(`/api/v1/admin/users/${targetPlayer.userId}/status`)
      .set('Authorization', `Bearer ${superAdminToken}`)
      .send({ status: 'SUSPENDED', reason: 'Comportamento abusivo' })
      .expect(200);
    expect(suspendRes.body.user.status).toBe('SUSPENDED');

    await request(app.getHttpServer())
      .get('/api/v1/users/me')
      .set('Authorization', `Bearer ${targetPlayer.token}`)
      .expect(401);
  });

  it('gere ciclo completo de Denúncias (jogador -> admin resolve), Replay Determinístico e AuditLogs', async () => {
    const p1 = await loginPlayer('925200001');
    const p2 = await loginPlayer('925200002');
    const adminToken = await loginAdmin('admin@naoteerrites.ao', 'AdminDev#2026!');

    // Cria partida real e executa jogada + desistência para ter eventos auditáveis
    const room = roomsService.createPublicMatchedRoom('TWO_PLAYERS', [
      { userId: p1.userId, username: 'Jogador1' },
      { userId: p2.userId, username: 'Jogador2' },
    ]);
    const { session } = runtimeService.startGameForRoom(room);
    const rolled = runtimeService.rollDice(session.gameId, p1.userId, session.state.seq);
    runtimeService.resign(session.gameId, p2.userId, rolled.session.state.seq);

    // Jogador 1 submete denúncia associada à partida
    const reportRes = await request(app.getHttpServer())
      .post('/api/v1/reports')
      .set('Authorization', `Bearer ${p1.token}`)
      .send({
        reportedUserId: p2.userId,
        gameId: session.gameId,
        category: 'INTENTIONAL_ABANDON',
        description: 'O adversário abandonou intencionalmente no início da partida.',
      })
      .expect(201);

    const reportId = reportRes.body.report.id as string;
    expect(reportRes.body.report.status).toBe('OPEN');

    // Admin inspecciona replay determinístico da partida contestada
    const replayRes = await request(app.getHttpServer())
      .get(`/api/v1/admin/games/${session.gameId}/replay`)
      .set('Authorization', `Bearer ${adminToken}`)
      .expect(200);
    expect(replayRes.body.replayVerified).toBe(true);
    expect(replayRes.body.totalEvents).toBeGreaterThanOrEqual(3);

    // Admin resolve a denúncia
    const resolveRes = await request(app.getHttpServer())
      .patch(`/api/v1/admin/reports/${reportId}`)
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ status: 'RESOLVED', resolutionNotes: 'Replay verificado; advertência registada.' })
      .expect(200);
    expect(resolveRes.body.report.status).toBe('RESOLVED');

    // Todas as acções constam no AuditLog imutável
    const logsRes = await request(app.getHttpServer())
      .get('/api/v1/admin/audit-logs')
      .set('Authorization', `Bearer ${adminToken}`)
      .expect(200);
    const actions = logsRes.body.logs.map((l: { action: string }) => l.action);
    expect(actions).toContain('REPORT_SUBMITTED');
    expect(actions).toContain('GAME_REPLAY_INSPECTED');
    expect(actions).toContain('REPORT_UPDATED');
  });
});
