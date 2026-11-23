import { Controller, Get, Req, UseGuards } from '@nestjs/common';
import { AuthGuard, AuthenticatedRequest } from '../auth/auth.guard';
import { GameRuntimeService } from '../game-runtime/game-runtime.service';

@Controller('leaderboard')
@UseGuards(AuthGuard)
export class LeaderboardController {
  constructor(private readonly runtimeService: GameRuntimeService) {}

  @Get()
  getLeaderboard(@Req() req: AuthenticatedRequest) {
    const entries = this.runtimeService.getLeaderboard(50);
    const myEntry = entries.find((e) => e.userId === req.user!.sub) ?? null;
    return {
      leaderboard: entries,
      myRank: myEntry?.rank ?? null,
    };
  }
}
