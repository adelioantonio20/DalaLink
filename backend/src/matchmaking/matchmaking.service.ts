import { Injectable } from '@nestjs/common';
import { AuthService } from '../auth/auth.service';
import { GameMode } from '../game-engine/board-topology';
import { RoomRecord, RoomsService } from '../rooms/rooms.service';

export interface QueueTicket {
  userId: string;
  username: string;
  mode: GameMode;
  status: 'SEARCHING' | 'MATCHED' | 'CANCELLED';
  matchedRoomId: string | null;
  matchedRoomCode: string | null;
  enqueuedAt: string;
  matchedAt: string | null;
}

@Injectable()
export class MatchmakingService {
  private readonly ticketsByUser = new Map<string, QueueTicket>();
  private readonly queues: Record<GameMode, string[]> = {
    TWO_PLAYERS: [],
    FOUR_PLAYERS: [],
  };

  constructor(
    private readonly roomsService: RoomsService,
    private readonly authService: AuthService,
  ) {}

  joinQueue(userId: string, mode: GameMode): { ticket: QueueTicket; matchedRoom: RoomRecord | null } {
    this.removeFromQueues(userId);
    const user = this.authService.getUserById(userId);

    const ticket: QueueTicket = {
      userId,
      username: user.username,
      mode,
      status: 'SEARCHING',
      matchedRoomId: null,
      matchedRoomCode: null,
      enqueuedAt: new Date().toISOString(),
      matchedAt: null,
    };
    this.ticketsByUser.set(userId, ticket);
    this.queues[mode].push(userId);

    const requiredPlayers = mode === 'TWO_PLAYERS' ? 2 : 4;
    if (this.queues[mode].length >= requiredPlayers) {
      const matchedUserIds = this.queues[mode].splice(0, requiredPlayers);
      const participants = matchedUserIds.map((uid) => {
        const t = this.ticketsByUser.get(uid)!;
        return { userId: t.userId, username: t.username };
      });

      const room = this.roomsService.createPublicMatchedRoom(mode, participants);
      const now = new Date().toISOString();

      for (const uid of matchedUserIds) {
        const t = this.ticketsByUser.get(uid)!;
        t.status = 'MATCHED';
        t.matchedRoomId = room.id;
        t.matchedRoomCode = room.roomCode;
        t.matchedAt = now;
      }

      return { ticket: this.ticketsByUser.get(userId)!, matchedRoom: room };
    }

    return { ticket, matchedRoom: null };
  }

  leaveQueue(userId: string): { removed: boolean } {
    this.removeFromQueues(userId);
    const removed = this.ticketsByUser.delete(userId);
    return { removed };
  }

  getStatus(userId: string): { inQueue: boolean; ticket: QueueTicket | null } {
    const ticket = this.ticketsByUser.get(userId) ?? null;
    return { inQueue: Boolean(ticket && ticket.status === 'SEARCHING'), ticket };
  }

  private removeFromQueues(userId: string): void {
    this.queues.TWO_PLAYERS = this.queues.TWO_PLAYERS.filter((id) => id !== userId);
    this.queues.FOUR_PLAYERS = this.queues.FOUR_PLAYERS.filter((id) => id !== userId);
  }
}
