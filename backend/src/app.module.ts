import { Module } from '@nestjs/common';
import { AuthModule } from './auth/auth.module';
import { GameEngineModule } from './game-engine/game-engine.module';
import { HealthModule } from './health/health.module';
import { MatchmakingModule } from './matchmaking/matchmaking.module';
import { RealtimeModule } from './realtime/realtime.module';
import { RoomsModule } from './rooms/rooms.module';
import { UsersModule } from './users/users.module';

@Module({
  imports: [
    HealthModule,
    AuthModule,
    UsersModule,
    RoomsModule,
    MatchmakingModule,
    GameEngineModule,
    RealtimeModule,
  ],
})
export class AppModule {}
