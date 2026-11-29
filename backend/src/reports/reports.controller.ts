import { Body, Controller, Post, Req, UseGuards } from '@nestjs/common';
import { IsIn, IsOptional, IsString, Length } from 'class-validator';
import { AuthGuard, AuthenticatedRequest } from '../auth/auth.guard';
import { ReportCategory, ReportsService } from './reports.service';

class CreateReportDto {
  @IsOptional()
  @IsString()
  reportedUserId?: string;

  @IsOptional()
  @IsString()
  gameId?: string;

  @IsIn(['CHEATING_SUSPICION', 'ABUSE', 'INTENTIONAL_ABANDON', 'BUG', 'OTHER'])
  category!: ReportCategory;

  @IsString()
  @Length(5, 600)
  description!: string;
}

@Controller('reports')
@UseGuards(AuthGuard)
export class ReportsController {
  constructor(private readonly reportsService: ReportsService) {}

  @Post()
  submit(@Req() req: AuthenticatedRequest, @Body() dto: CreateReportDto) {
    const report = this.reportsService.createReport({
      reporterUserId: req.user!.sub,
      reportedUserId: dto.reportedUserId ?? null,
      gameId: dto.gameId ?? null,
      category: dto.category,
      description: dto.description,
    });
    return { report };
  }
}
