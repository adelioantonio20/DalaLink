import { Controller, Get, Param, Req, UseGuards } from '@nestjs/common';
import { AuthGuard, AuthenticatedRequest } from '../auth/auth.guard';
import { GameRuntimeService } from '../game-runtime/game-runtime.service';

@Controller('games')
@UseGuards(AuthGuard)
export class GamesController {
  constructor(private readonly runtimeService: GameRuntimeService) {}

  @Get('history')
  getMyHistory(@Req() req: AuthenticatedRequest) {
    return {
      history: this.runtimeService.getHistoryForUser(req.user!.sub),
    };
  }

  @Get(':gameId')
  getGame(@Param('gameId') gameId: string) {
    return {
      game: this.runtimeService.getGameSummary(gameId),
    };
  }

  @Get(':gameId/events')
  getEvents(@Param('gameId') gameId: string) {
    return this.runtimeService.getGameEvents(gameId);
  }
}
