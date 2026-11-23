import { Controller, Get } from '@nestjs/common';
import { GameEngineService } from './game-engine.service';

@Controller('engine')
export class GameEngineController {
  constructor(private readonly gameEngineService: GameEngineService) {}

  @Get('status')
  getStatus() {
    return this.gameEngineService.getStatus();
  }
}
