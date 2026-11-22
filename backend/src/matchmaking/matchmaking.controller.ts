import { Body, Controller, Delete, Get, Post, Req, UseGuards } from '@nestjs/common';
import { IsIn } from 'class-validator';
import { AuthGuard, AuthenticatedRequest } from '../auth/auth.guard';
import { GameMode } from '../game-engine/board-topology';
import { MatchmakingService } from './matchmaking.service';

class JoinMatchmakingDto {
  @IsIn(['TWO_PLAYERS', 'FOUR_PLAYERS'])
  mode!: GameMode;
}

@Controller('matchmaking')
@UseGuards(AuthGuard)
export class MatchmakingController {
  constructor(private readonly matchmakingService: MatchmakingService) {}

  @Post('join')
  join(@Req() req: AuthenticatedRequest, @Body() dto: JoinMatchmakingDto) {
    return { ticket: this.matchmakingService.joinQueue(req.user!.sub, dto.mode) };
  }

  @Delete('leave')
  leave(@Req() req: AuthenticatedRequest) {
    return this.matchmakingService.leaveQueue(req.user!.sub);
  }

  @Get('status')
  status(@Req() req: AuthenticatedRequest) {
    return this.matchmakingService.getStatus(req.user!.sub);
  }
}
