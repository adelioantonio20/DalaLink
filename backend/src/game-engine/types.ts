import { GameMode, PlayerColor } from './board-topology';

export type TurnPhase = 'AWAITING_ROLL' | 'AWAITING_MOVE' | 'FINISHED';
export type PieceZone = 'BASE' | 'PERIMETER' | 'CORRIDOR' | 'GOAL';
export type PlayerMatchStatus = 'ACTIVE' | 'FINISHED' | 'FORFEITED';

export interface PieceState {
  pieceIndex: number; // 0..3
  zone: PieceZone;
  /**
   * Progresso relativo do jogador ao longo do percurso oficial aprovado:
   * -1 = BASE
   * 0..75 = PERIMETER (0 = casa F de partida; 75 = casa FICHA própria)
   * 76..84 = CORRIDOR (casas 1..9 do corredor individual)
   * 85 = GOAL (área central META)
   */
  progress: number;
  /** Índice global 0..79 no percurso principal quando zone === 'PERIMETER'; null caso contrário. */
  trackIndex: number | null;
}

export interface PlayerState {
  userId: string;
  username: string;
  seatIndex: number;
  color: PlayerColor;
  status: PlayerMatchStatus;
  pieces: PieceState[];
  capturesCount: number;
  finishRank: number | null;
}

export interface LegalMove {
  pieceIndex: number;
  fromZone: PieceZone;
  fromProgress: number;
  toZone: PieceZone;
  toProgress: number;
  toTrackIndex: number | null;
  wouldCapture: boolean;
}

export interface GameEvent {
  seq: number;
  type:
    | 'GAME_STARTED'
    | 'DICE_ROLLED'
    | 'PIECE_MOVED'
    | 'PIECE_CAPTURED'
    | 'TURN_PASSED'
    | 'CONSECUTIVE_ROLL_PENALTY'
    | 'PLAYER_RESIGNED'
    | 'GAME_FINISHED';
  actorUserId: string | null;
  timestampUtc: string;
  payload: Record<string, unknown>;
}

export interface GameResult {
  winnerUserId: string | null;
  endReason: 'NORMAL_WIN' | 'FORFEIT' | 'DISCONNECT_TIMEOUT';
  placements: Array<{
    rank: number;
    userId: string;
    color: PlayerColor;
    piecesInGoal: number;
    totalProgress: number;
  }>;
}

export interface GameState {
  gameId: string;
  mode: GameMode;
  rulesVersion: string;
  rulesApprovedByPo: boolean;
  seq: number;
  turnIndex: number;
  turnPhase: TurnPhase;
  lastDiceValue: number | null;
  consecutiveBonusRolls: number;
  legalMoves: LegalMove[];
  players: PlayerState[];
  result: GameResult | null;
}

export interface CreateGamePlayerInput {
  userId: string;
  username: string;
}

export interface CreateGameInput {
  gameId: string;
  mode: GameMode;
  players: CreateGamePlayerInput[];
}
