import { randomUUID } from 'node:crypto';
import { Injectable, NotFoundException } from '@nestjs/common';
import { AuditService } from '../audit/audit.service';

export type ReportCategory =
  | 'CHEATING_SUSPICION'
  | 'ABUSE'
  | 'INTENTIONAL_ABANDON'
  | 'BUG'
  | 'OTHER';

export type ReportStatus = 'OPEN' | 'IN_REVIEW' | 'RESOLVED' | 'DISMISSED';

export interface ReportRecord {
  id: string;
  reporterUserId: string;
  reportedUserId: string | null;
  gameId: string | null;
  category: ReportCategory;
  description: string;
  status: ReportStatus;
  assignedAdminId: string | null;
  resolutionNotes: string | null;
  createdAt: string;
  updatedAt: string;
}

@Injectable()
export class ReportsService {
  private readonly reportsById = new Map<string, ReportRecord>();

  constructor(private readonly auditService: AuditService) {}

  createReport(input: {
    reporterUserId: string;
    reportedUserId?: string | null;
    gameId?: string | null;
    category: ReportCategory;
    description: string;
  }): ReportRecord {
    const now = new Date().toISOString();
    const record: ReportRecord = {
      id: randomUUID(),
      reporterUserId: input.reporterUserId,
      reportedUserId: input.reportedUserId ?? null,
      gameId: input.gameId ?? null,
      category: input.category,
      description: input.description.trim(),
      status: 'OPEN',
      assignedAdminId: null,
      resolutionNotes: null,
      createdAt: now,
      updatedAt: now,
    };

    this.reportsById.set(record.id, record);
    this.auditService.record({
      actorType: 'USER',
      actorId: input.reporterUserId,
      action: 'REPORT_SUBMITTED',
      targetType: 'REPORT',
      targetId: record.id,
      metadata: {
        category: record.category,
        reportedUserId: record.reportedUserId,
        gameId: record.gameId,
      },
    });

    return record;
  }

  listReports(statusFilter?: ReportStatus): ReportRecord[] {
    const all = Array.from(this.reportsById.values()).sort((a, b) =>
      b.createdAt.localeCompare(a.createdAt),
    );
    if (!statusFilter) return all;
    return all.filter((r) => r.status === statusFilter);
  }

  updateReportStatus(
    reportId: string,
    adminId: string,
    status: ReportStatus,
    resolutionNotes?: string,
  ): ReportRecord {
    const report = this.reportsById.get(reportId);
    if (!report) {
      throw new NotFoundException({ code: 'REPORT_NOT_FOUND', message: 'Denúncia não encontrada.' });
    }
    report.status = status;
    report.assignedAdminId = adminId;
    if (resolutionNotes !== undefined) {
      report.resolutionNotes = resolutionNotes.trim();
    }
    report.updatedAt = new Date().toISOString();

    this.auditService.record({
      actorType: 'ADMIN',
      actorId: adminId,
      action: 'REPORT_UPDATED',
      targetType: 'REPORT',
      targetId: report.id,
      metadata: {
        status,
        resolutionNotes: report.resolutionNotes,
      },
    });

    return report;
  }
}
