import { Body, Controller, Get, Param, Post, Req, UseGuards } from '@nestjs/common';
import { IsBoolean, IsIn } from 'class-validator';
import { AuthGuard, AuthenticatedRequest } from '../auth/auth.guard';
import { AuthService } from '../auth/auth.service';
import { GameMode } from '../game-engine/board-topology';
import { RoomsService } from './rooms.service';

class CreateRoomDto {
  @IsIn(['TWO_PLAYERS', 'FOUR_PLAYERS'])
  mode!: GameMode;
}

class ReadyDto {
  @IsBoolean()
  ready!: boolean;
}

@Controller('rooms')
@UseGuards(AuthGuard)
export class RoomsController {
  constructor(
    private readonly roomsService: RoomsService,
    private readonly authService: AuthService,
  ) {}

  @Post()
  create(@Req() req: AuthenticatedRequest, @Body() dto: CreateRoomDto) {
    const user = this.authService.getUserById(req.user!.sub);
    const room = this.roomsService.createPrivateRoom(user.id, user.username, dto.mode);
    return {
      room,
      inviteUrl: `https://naoteerrites.ao/sala/${room.roomCode}`,
    };
  }

  @Get(':roomCode')
  getOne(@Param('roomCode') roomCode: string) {
    return { room: this.roomsService.getRoomByCode(roomCode) };
  }

  @Post(':roomCode/join')
  join(@Req() req: AuthenticatedRequest, @Param('roomCode') roomCode: string) {
    const user = this.authService.getUserById(req.user!.sub);
    return { room: this.roomsService.joinRoom(roomCode, user.id, user.username) };
  }

  @Post(':roomCode/ready')
  ready(@Req() req: AuthenticatedRequest, @Param('roomCode') roomCode: string, @Body() dto: ReadyDto) {
    return { room: this.roomsService.setReady(roomCode, req.user!.sub, dto.ready) };
  }

  @Post(':roomCode/cancel')
  cancel(@Req() req: AuthenticatedRequest, @Param('roomCode') roomCode: string) {
    return { room: this.roomsService.cancelRoom(roomCode, req.user!.sub) };
  }
}
