import { Module } from '@nestjs/common';
import { GameEngineController } from './game-engine.controller';
import { GameEngineService } from './game-engine.service';

@Module({
  controllers: [GameEngineController],
  providers: [GameEngineService],
  exports: [GameEngineService],
})
export class GameEngineModule {}
