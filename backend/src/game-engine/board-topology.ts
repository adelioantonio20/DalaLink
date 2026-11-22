import * as fs from 'node:fs';
import * as path from 'node:path';

export type PlayerColor = 'BLUE' | 'RED' | 'GREEN' | 'PURPLE';
export type GameMode = 'TWO_PLAYERS' | 'FOUR_PLAYERS';

export interface ApprovedBoardSpec {
  schemaVersion: string;
  status: 'APPROVED_BY_PO';
  boardName: string;
  metrics: {
    maxPlayers: number;
    piecesPerPlayer: number;
    totalPieces: number;
    perimeterTrackLength: number;
    stepsFromStartToOwnFicha: number;
    corridorLengthPerPlayer: number;
    totalStepsFromStartToGoal: number;
    fCellsCount: number;
    fichaCellsCount: number;
    corridorLabels: string[];
  };
  twoPlayerOpposingSeats: [PlayerColor, PlayerColor];
  orientation: {
    approvedMode: 'ORIGINAL_IMAGE_CCW';
    direction: 'COUNTER_CLOCKWISE';
    fichaOwnerByArm: Record<'TOP' | 'RIGHT' | 'BOTTOM' | 'LEFT', PlayerColor>;
    players: Record<
      PlayerColor,
      {
        startTrackIndex: number;
        secondarySafeFIndex: number;
        fichaTrackIndex: number;
        corridorArm: 'TOP' | 'RIGHT' | 'BOTTOM' | 'LEFT';
      }
    >;
  };
}

/**
 * Contrato configurável preparado para a Fase 3 (ADR-008).
 * Todas as regras tradicionais não confirmadas permanecem explicitamente pendentes de aprovação do PO.
 */
export interface PendingRuleSetContract {
  rulesApprovedByPo: false;
  boardOrientation: 'ORIGINAL_IMAGE_CCW';
  perimeterTrackLength: 80;
  corridorLength: 9;
  pendingDecisions: readonly string[];
}

function loadApprovedBoardSpec(): ApprovedBoardSpec {
  const candidates = [
    path.resolve(__dirname, '../../../docs/BOARD_SPEC.json'),
    path.resolve(process.cwd(), '../docs/BOARD_SPEC.json'),
    path.resolve(process.cwd(), 'docs/BOARD_SPEC.json'),
  ];
  for (const candidate of candidates) {
    if (fs.existsSync(candidate)) {
      return JSON.parse(fs.readFileSync(candidate, 'utf8')) as ApprovedBoardSpec;
    }
  }
  throw new Error('Não foi possível localizar docs/BOARD_SPEC.json (fonte única da geometria do tabuleiro).');
}

export const BOARD_SPEC: ApprovedBoardSpec = loadApprovedBoardSpec();

export const PHASE2_ENGINE_CONTRACT: PendingRuleSetContract = {
  rulesApprovedByPo: false,
  boardOrientation: 'ORIGINAL_IMAGE_CCW',
  perimeterTrackLength: 80,
  corridorLength: 9,
  pendingDecisions: [
    'baseExitRollValues',
    'fichaExitAndEntryRules',
    'capturePolicy',
    'extraTurnPolicy',
    'barrierPolicy',
    'penaltiesAndTimeouts',
  ],
};
