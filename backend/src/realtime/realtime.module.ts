import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { GameRuntimeModule } from '../game-runtime/game-runtime.module';
import { RoomsModule } from '../rooms/rooms.module';
import { GameGateway } from './game.gateway';

@Module({
  imports: [AuthModule, RoomsModule, GameRuntimeModule],
  providers: [GameGateway],
})
export class RealtimeModule {}
