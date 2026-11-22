import { Controller, Get } from '@nestjs/common';
import { loadAppConfig } from '../config/app.config';
import { BOARD_SPEC } from '../game-engine/board-topology';

@Controller('health')
export class HealthController {
  @Get('live')
  live() {
    return {
      status: 'ok',
      service: 'nao-te-errites-backend',
      timestampUtc: new Date().toISOString(),
    };
  }

  @Get('ready')
  ready() {
    const config = loadAppConfig();
    return {
      status: 'ready',
      mode: 'P2P_SOCIAL_MVP',
      financialModuleEnabled: config.financialModuleEnabled,
      boardSpecStatus: BOARD_SPEC.status,
      boardOrientation: BOARD_SPEC.orientation.approvedMode,
      timestampUtc: new Date().toISOString(),
    };
  }
}
