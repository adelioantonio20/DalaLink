import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { IsEmail, IsIn, IsOptional, IsString, Length } from 'class-validator';
import { AuditService } from '../audit/audit.service';
import { AuthService, UserRecord } from '../auth/auth.service';
import { loadAppConfig } from '../config/app.config';
import { GameEngineService } from '../game-engine/game-engine.service';
import { GameRuntimeService } from '../game-runtime/game-runtime.service';
import { ReportStatus, ReportsService } from '../reports/reports.service';
import { AdminAuthService } from './admin-auth.service';
import { AdminAuthenticatedRequest, AdminRbacGuard, AdminRoles } from './admin-rbac.guard';

class AdminLoginDto {
  @IsEmail()
  email!: string;

  @IsString()
  @Length(6, 128)
  password!: string;
}

class UpdateUserStatusDto {
  @IsIn(['ACTIVE', 'SUSPENDED', 'BANNED'])
  status!: UserRecord['status'];

  @IsOptional()
  @IsString()
  reason?: string;
}

class UpdateReportDto {
  @IsIn(['OPEN', 'IN_REVIEW', 'RESOLVED', 'DISMISSED'])
  status!: ReportStatus;

  @IsOptional()
  @IsString()
  resolutionNotes?: string;
}

@Controller('admin')
export class AdminController {
  constructor(
    private readonly adminAuthService: AdminAuthService,
    private readonly authService: AuthService,
    private readonly runtimeService: GameRuntimeService,
    private readonly reportsService: ReportsService,
    private readonly auditService: AuditService,
    private readonly engineService: GameEngineService,
  ) {}

  @Post('auth/login')
  login(@Body() dto: AdminLoginDto) {
    return this.adminAuthService.login(dto.email, dto.password);
  }

  @Get('metrics/overview')
  @UseGuards(AdminRbacGuard)
  getOverview() {
    const users = this.authService.listAllUsers();
    const games = this.runtimeService.listAllGames();
    const reports = this.reportsService.listReports();
    const engineStatus = this.engineService.getStatus();
    const config = loadAppConfig();

    return {
      metrics: {
        totalUsers: users.length,
        activeUsers: users.filter((u) => u.status === 'ACTIVE').length,
        restrictedUsers: users.filter((u) => u.status !== 'ACTIVE').length,
        totalGames: games.length,
        activeGames: games.filter((g) => g.status === 'IN_PROGRESS').length,
        completedGames: games.filter((g) => g.status === 'COMPLETED').length,
        openReports: reports.filter((r) => r.status === 'OPEN' || r.status === 'IN_REVIEW').length,
        totalAuditLogs: this.auditService.count(),
      },
      governance: {
        financialModuleEnabled: config.financialModuleEnabled,
        rulesApprovalStatus: engineStatus.rulesApprovalStatus,
        pendingRuleIds: engineStatus.pendingRuleIds,
        boardOrientation: engineStatus.boardSpec.orientation,
      },
      timestampUtc: new Date().toISOString(),
    };
  }

  @Get('users')
  @UseGuards(AdminRbacGuard)
  listUsers() {
    return { users: this.authService.listAllUsers() };
  }

  @Patch('users/:id/status')
  @UseGuards(AdminRbacGuard)
  @AdminRoles('SUPER_ADMIN', 'MODERATOR')
  updateUserStatus(
    @Req() req: AdminAuthenticatedRequest,
    @Param('id') userId: string,
    @Body() dto: UpdateUserStatusDto,
  ) {
    const user = this.authService.updateUserStatus(userId, dto.status);
    this.auditService.record({
      actorType: 'ADMIN',
      actorId: req.admin!.sub,
      action: 'USER_STATUS_CHANGED',
      targetType: 'USER',
      targetId: userId,
      metadata: {
        newStatus: dto.status,
        reason: dto.reason ?? null,
        adminEmail: req.admin!.email,
      },
    });
    return { user };
  }

  @Get('games')
  @UseGuards(AdminRbacGuard)
  listGames() {
    return { games: this.runtimeService.listAllGames() };
  }

  @Get('games/:id/replay')
  @UseGuards(AdminRbacGuard)
  replayGame(@Req() req: AdminAuthenticatedRequest, @Param('id') gameId: string) {
    const replay = this.runtimeService.verifyGameReplay(gameId);
    this.auditService.record({
      actorType: 'ADMIN',
      actorId: req.admin!.sub,
      action: 'GAME_REPLAY_INSPECTED',
      targetType: 'GAME',
      targetId: gameId,
      metadata: { replayVerified: replay.replayVerified, totalEvents: replay.totalEvents },
    });
    return replay;
  }

  @Get('reports')
  @UseGuards(AdminRbacGuard)
  listReports(@Query('status') status?: ReportStatus) {
    return { reports: this.reportsService.listReports(status) };
  }

  @Patch('reports/:id')
  @UseGuards(AdminRbacGuard)
  @AdminRoles('SUPER_ADMIN', 'MODERATOR', 'SUPPORT')
  updateReport(
    @Req() req: AdminAuthenticatedRequest,
    @Param('id') reportId: string,
    @Body() dto: UpdateReportDto,
  ) {
    const report = this.reportsService.updateReportStatus(
      reportId,
      req.admin!.sub,
      dto.status,
      dto.resolutionNotes,
    );
    return { report };
  }

  @Get('audit-logs')
  @UseGuards(AdminRbacGuard)
  listAuditLogs(@Query('limit') limit?: string) {
    return { logs: this.auditService.list(limit ? Number(limit) : 100) };
  }
}
