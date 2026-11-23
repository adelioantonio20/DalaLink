import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { GameRuntimeModule } from '../game-runtime/game-runtime.module';
import { UsersController } from './users.controller';

@Module({
  imports: [AuthModule, GameRuntimeModule],
  controllers: [UsersController],
})
export class UsersModule {}
