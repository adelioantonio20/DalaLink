import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { GameEngineModule } from '../game-engine/game-engine.module';
import { GameRuntimeModule } from '../game-runtime/game-runtime.module';
import { ReportsModule } from '../reports/reports.module';
import { AdminAuthService } from './admin-auth.service';
import { AdminController } from './admin.controller';
import { AdminRbacGuard } from './admin-rbac.guard';

@Module({
  imports: [AuthModule, GameRuntimeModule, ReportsModule, GameEngineModule],
  controllers: [AdminController],
  providers: [AdminAuthService, AdminRbacGuard],
})
export class AdminModule {}
