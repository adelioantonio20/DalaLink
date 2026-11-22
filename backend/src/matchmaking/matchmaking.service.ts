import { Injectable } from '@nestjs/common';
import { GameMode } from '../game-engine/board-topology';

export interface QueueTicket {
  userId: string;
  mode: GameMode;
  status: 'SEARCHING' | 'CANCELLED';
  enqueuedAt: string;
}

@Injectable()
export class MatchmakingService {
  private readonly ticketsByUser = new Map<string, QueueTicket>();

  joinQueue(userId: string, mode: GameMode): QueueTicket {
    const ticket: QueueTicket = {
      userId,
      mode,
      status: 'SEARCHING',
      enqueuedAt: new Date().toISOString(),
    };
    this.ticketsByUser.set(userId, ticket);
    return ticket;
  }

  leaveQueue(userId: string): { removed: boolean } {
    const removed = this.ticketsByUser.delete(userId);
    return { removed };
  }

  getStatus(userId: string): { inQueue: boolean; ticket: QueueTicket | null } {
    const ticket = this.ticketsByUser.get(userId) ?? null;
    return { inQueue: Boolean(ticket), ticket };
  }
}
