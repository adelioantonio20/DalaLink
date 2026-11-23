import { Module } from '@nestjs/common';
import { AuthModule } from './auth/auth.module';
import { GameEngineModule } from './game-engine/game-engine.module';
import { GameRuntimeModule } from './game-runtime/game-runtime.module';
import { GamesModule } from './games/games.module';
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
    GameRuntimeModule,
    GamesModule,
    RealtimeModule,
  ],
})
export class AppModule {}
