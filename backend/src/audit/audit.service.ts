import { randomUUID } from 'node:crypto';
import { Injectable } from '@nestjs/common';

export type AuditActorType = 'ADMIN' | 'USER' | 'SYSTEM';

export interface AuditLogEntry {
  id: string;
  actorType: AuditActorType;
  actorId: string | null;
  action: string;
  targetType: string;
  targetId: string | null;
  metadata: Record<string, unknown>;
  createdAt: string;
}

/**
 * Registo append-only de auditoria (PRD Secção 7 / SECURITY.md).
 * Entradas gravadas não podem ser alteradas nem eliminadas em operação normal.
 */
@Injectable()
export class AuditService {
  private readonly entries: AuditLogEntry[] = [];

  record(input: {
    actorType: AuditActorType;
    actorId: string | null;
    action: string;
    targetType: string;
    targetId?: string | null;
    metadata?: Record<string, unknown>;
  }): AuditLogEntry {
    const entry: AuditLogEntry = Object.freeze({
      id: randomUUID(),
      actorType: input.actorType,
      actorId: input.actorId,
      action: input.action,
      targetType: input.targetType,
      targetId: input.targetId ?? null,
      metadata: { ...(input.metadata ?? {}) },
      createdAt: new Date().toISOString(),
    });
    this.entries.unshift(entry);
    return entry;
  }

  list(limit = 100): AuditLogEntry[] {
    return this.entries.slice(0, Math.max(1, Math.min(limit, 500)));
  }

  count(): number {
    return this.entries.length;
  }
}
