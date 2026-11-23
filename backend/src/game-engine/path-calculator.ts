import { BOARD_SPEC, PlayerColor } from './board-topology';
import { SafeCellPolicy } from './rules.config';
import { PieceZone } from './types';

export const PERIMETER_LENGTH = BOARD_SPEC.metrics.perimeterTrackLength; // 80
export const STEPS_TO_OWN_FICHA = BOARD_SPEC.metrics.stepsFromStartToOwnFicha; // 75
export const CORRIDOR_LENGTH = BOARD_SPEC.metrics.corridorLengthPerPlayer; // 9
export const GOAL_PROGRESS = BOARD_SPEC.metrics.totalStepsFromStartToGoal; // 85

const F_CELL_INDICES = new Set<number>([0, 10, 20, 30, 40, 50, 60, 70]);
const FICHA_CELL_INDICES = new Set<number>([15, 35, 55, 75]);

/**
 * Converte o progresso relativo de um jogador (0..75 no percurso principal)
 * no índice global exacto 0..79, respeitando a Disposição Original da Imagem (Anti-horário).
 */
export function progressToTrackIndex(color: PlayerColor, progress: number): number | null {
  if (progress < 0 || progress > STEPS_TO_OWN_FICHA) {
    return null;
  }
  const startIdx = BOARD_SPEC.orientation.players[color].startTrackIndex;
  // Sentido anti-horário aprovado em ADR-006: decrementa o índice horário em módulo 80
  return ((startIdx - progress) % PERIMETER_LENGTH + PERIMETER_LENGTH) % PERIMETER_LENGTH;
}

export function progressToZone(progress: number): PieceZone {
  if (progress < 0) return 'BASE';
  if (progress <= STEPS_TO_OWN_FICHA) return 'PERIMETER';
  if (progress < GOAL_PROGRESS) return 'CORRIDOR';
  return 'GOAL';
}

export function isFCell(trackIndex: number): boolean {
  return F_CELL_INDICES.has(trackIndex);
}

export function isFichaCell(trackIndex: number): boolean {
  return FICHA_CELL_INDICES.has(trackIndex);
}

export function isSafeTrackCell(trackIndex: number, policy: SafeCellPolicy): boolean {
  if (policy === 'NONE') return false;
  if (policy === 'F_ONLY') return isFCell(trackIndex);
  return isFCell(trackIndex) || isFichaCell(trackIndex);
}

/**
 * Ordem anti-horária de assentos para 4 jogadores (alinhada à imagem de referência):
 * Azul (Sup. Esq.) -> Roxo (Inf. Esq.) -> Verde (Inf. Dir.) -> Vermelho (Sup. Dir.)
 */
export const FOUR_PLAYER_CCW_SEAT_ORDER: readonly PlayerColor[] = [
  'BLUE',
  'PURPLE',
  'GREEN',
  'RED',
];
