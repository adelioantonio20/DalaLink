import { Body, Controller, Get, Param, Patch, Post, Req, UseGuards } from '@nestjs/common';
import { IsString, Length } from 'class-validator';
import { AuthGuard, AuthenticatedRequest } from '../auth/auth.guard';
import { AuthService } from '../auth/auth.service';

class UpdateProfileDto {
  @IsString()
  @Length(3, 24)
  username!: string;
}

@Controller('users')
@UseGuards(AuthGuard)
export class UsersController {
  constructor(private readonly authService: AuthService) {}

  @Get('me')
  getMe(@Req() req: AuthenticatedRequest) {
    const user = this.authService.getUserById(req.user!.sub);
    return {
      user,
      activeGameId: null,
      financialModuleEnabled: false,
    };
  }

  @Patch('me')
  updateMe(@Req() req: AuthenticatedRequest, @Body() dto: UpdateProfileDto) {
    return { user: this.authService.updateUsername(req.user!.sub, dto.username) };
  }

  @Post(':userId/block')
  blockUser(@Req() req: AuthenticatedRequest, @Param('userId') targetUserId: string) {
    return this.authService.blockUser(req.user!.sub, targetUserId);
  }
}
