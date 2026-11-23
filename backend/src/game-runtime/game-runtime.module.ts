import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { GameEngineModule } from '../game-engine/game-engine.module';
import { RoomsModule } from '../rooms/rooms.module';
import { GameRuntimeService } from './game-runtime.service';

@Module({
  imports: [AuthModule, RoomsModule, GameEngineModule],
  providers: [GameRuntimeService],
  exports: [GameRuntimeService],
})
export class GameRuntimeModule {}
