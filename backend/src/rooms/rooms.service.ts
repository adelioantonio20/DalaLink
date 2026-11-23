import { randomInt, randomUUID } from 'node:crypto';
import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { BOARD_SPEC, GameMode, PlayerColor } from '../game-engine/board-topology';
import { FOUR_PLAYER_CCW_SEAT_ORDER } from '../game-engine/path-calculator';

export interface RoomPlayer {
  userId: string;
  username: string;
  seatIndex: number;
  color: PlayerColor;
  isReady: boolean;
}

export interface RoomRecord {
  id: string;
  roomCode: string;
  hostUserId: string | null;
  mode: GameMode;
  visibility: 'PRIVATE' | 'PUBLIC';
  status: 'WAITING' | 'COUNTDOWN' | 'IN_GAME' | 'FINISHED' | 'CANCELLED';
  maxPlayers: 2 | 4;
  activeGameId: string | null;
  players: RoomPlayer[];
  createdAt: string;
}

@Injectable()
export class RoomsService {
  private readonly roomsByCode = new Map<string, RoomRecord>();
  private readonly roomsById = new Map<string, RoomRecord>();

  createPrivateRoom(hostUserId: string, hostUsername: string, mode: GameMode): RoomRecord {
    const maxPlayers: 2 | 4 = mode === 'TWO_PLAYERS' ? 2 : 4;
    const roomCode = this.generateUniqueCode();
    const firstColor =
      mode === 'TWO_PLAYERS' ? BOARD_SPEC.twoPlayerOpposingSeats[0] : FOUR_PLAYER_CCW_SEAT_ORDER[0];

    const room: RoomRecord = {
      id: randomUUID(),
      roomCode,
      hostUserId,
      mode,
      visibility: 'PRIVATE',
      status: 'WAITING',
      maxPlayers,
      activeGameId: null,
      players: [
        {
          userId: hostUserId,
          username: hostUsername,
          seatIndex: 0,
          color: firstColor,
          isReady: false,
        },
      ],
      createdAt: new Date().toISOString(),
    };

    this.roomsByCode.set(roomCode, room);
    this.roomsById.set(room.id, room);
    return room;
  }

  createPublicMatchedRoom(
    mode: GameMode,
    participants: Array<{ userId: string; username: string }>,
  ): RoomRecord {
    const maxPlayers: 2 | 4 = mode === 'TWO_PLAYERS' ? 2 : 4;
    const palette =
      mode === 'TWO_PLAYERS' ? BOARD_SPEC.twoPlayerOpposingSeats : FOUR_PLAYER_CCW_SEAT_ORDER;
    const roomCode = this.generateUniqueCode();

    const room: RoomRecord = {
      id: randomUUID(),
      roomCode,
      hostUserId: null,
      mode,
      visibility: 'PUBLIC',
      status: 'WAITING',
      maxPlayers,
      activeGameId: null,
      players: participants.slice(0, maxPlayers).map((p, seatIndex) => ({
        userId: p.userId,
        username: p.username,
        seatIndex,
        color: palette[seatIndex],
        isReady: false,
      })),
      createdAt: new Date().toISOString(),
    };

    this.roomsByCode.set(roomCode, room);
    this.roomsById.set(room.id, room);
    return room;
  }

  getRoomByCode(rawCode: string): RoomRecord {
    const code = rawCode.trim().toUpperCase();
    const room = this.roomsByCode.get(code);
    if (!room) {
      throw new NotFoundException({ code: 'ROOM_NOT_FOUND', message: 'Sala não encontrada.' });
    }
    return room;
  }

  getRoomById(roomId: string): RoomRecord {
    const room = this.roomsById.get(roomId);
    if (!room) {
      throw new NotFoundException({ code: 'ROOM_NOT_FOUND', message: 'Sala não encontrada.' });
    }
    return room;
  }

  joinRoom(rawCode: string, userId: string, username: string): RoomRecord {
    const room = this.getRoomByCode(rawCode);
    if (room.status !== 'WAITING') {
      throw new BadRequestException({ code: 'ROOM_NOT_JOINABLE', message: 'Esta sala já não aceita novos jogadores.' });
    }
    if (room.players.some((p) => p.userId === userId)) {
      return room;
    }
    if (room.players.length >= room.maxPlayers) {
      throw new ConflictException({ code: 'ROOM_FULL', message: 'A sala já atingiu o número máximo de jogadores.' });
    }

    const seatIndex = room.players.length;
    const palette =
      room.mode === 'TWO_PLAYERS' ? BOARD_SPEC.twoPlayerOpposingSeats : FOUR_PLAYER_CCW_SEAT_ORDER;
    const color = palette[seatIndex];

    room.players.push({
      userId,
      username,
      seatIndex,
      color,
      isReady: false,
    });
    return room;
  }

  leaveRoom(rawCode: string, userId: string): RoomRecord {
    const room = this.getRoomByCode(rawCode);
    if (room.status !== 'WAITING') {
      throw new BadRequestException({ code: 'CANNOT_LEAVE_ACTIVE_ROOM', message: 'Não é possível sair após início.' });
    }
    room.players = room.players.filter((p) => p.userId !== userId);
    if (room.players.length === 0) {
      room.status = 'CANCELLED';
    }
    return room;
  }

  setReady(rawCode: string, userId: string, ready: boolean): RoomRecord {
    const room = this.getRoomByCode(rawCode);
    return this.setReadyById(room.id, userId, ready);
  }

  setReadyById(roomId: string, userId: string, ready: boolean): RoomRecord {
    const room = this.getRoomById(roomId);
    if (room.status !== 'WAITING' && room.status !== 'COUNTDOWN') {
      throw new BadRequestException({ code: 'ROOM_NOT_WAITING', message: 'A sala não está em espera.' });
    }
    const player = room.players.find((p) => p.userId === userId);
    if (!player) {
      throw new ForbiddenException({ code: 'NOT_IN_ROOM', message: 'Utilizador não pertence a esta sala.' });
    }
    player.isReady = ready;
    if (room.players.length === room.maxPlayers && room.players.every((p) => p.isReady)) {
      room.status = 'COUNTDOWN';
    } else {
      room.status = 'WAITING';
    }
    return room;
  }

  markInGame(roomId: string, gameId: string): RoomRecord {
    const room = this.getRoomById(roomId);
    room.status = 'IN_GAME';
    room.activeGameId = gameId;
    return room;
  }

  markFinished(roomId: string): void {
    const room = this.roomsById.get(roomId);
    if (room) {
      room.status = 'FINISHED';
    }
  }

  cancelRoom(rawCode: string, userId: string): RoomRecord {
    const room = this.getRoomByCode(rawCode);
    if (room.hostUserId !== userId) {
      throw new ForbiddenException({ code: 'ONLY_HOST_CAN_CANCEL', message: 'Apenas o anfitrião pode cancelar a sala.' });
    }
    room.status = 'CANCELLED';
    return room;
  }

  private generateUniqueCode(): string {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    for (let attempt = 0; attempt < 20; attempt++) {
      let suffix = '';
      for (let i = 0; i < 4; i++) {
        suffix += alphabet[randomInt(0, alphabet.length)];
      }
      const candidate = `NTE-${suffix}`;
      if (!this.roomsByCode.has(candidate)) {
        return candidate;
      }
    }
    return `NTE-${randomInt(1000, 9999)}`;
  }
}
