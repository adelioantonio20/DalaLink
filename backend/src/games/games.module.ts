import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { GameRuntimeModule } from '../game-runtime/game-runtime.module';
import { GamesController } from './games.controller';
import { LeaderboardController } from './leaderboard.controller';

@Module({
  imports: [AuthModule, GameRuntimeModule],
  controllers: [GamesController, LeaderboardController],
})
export class GamesModule {}
