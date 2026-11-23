export type RuleApprovalStatus = 'PENDING_PO_APPROVAL' | 'APPROVED_BY_PO';

export type SafeCellPolicy = 'NONE' | 'F_ONLY' | 'F_AND_FICHA';
export type OvershootPolicy = 'BLOCK_MOVE' | 'BOUNCE_BACK';
export type ConsecutiveRollPenaltyPolicy = 'NONE' | 'LOSE_TURN';
export type StackingPolicy = 'ALLOW_SHARED' | 'PROTECTED_PAIR' | 'IMPENETRABLE_BARRIER';
export type FinishModePolicy = 'FIRST_WINNER_ENDS_GAME' | 'CONTINUE_FOR_PODIUM';

/**
 * Configuração 100% parametrizada das regras do Motor de Jogo (ADR-008).
 * Nenhuma regra tradicional não confirmada pode ser hardcoded na lógica do motor.
 */
export interface RuleSetConfig {
  rulesVersion: string;
  approvalStatus: RuleApprovalStatus;
  /** Lista explícita das regras (docs/GAME_RULES.md) que ainda aguardam aprovação formal do PO. */
  pendingRuleIds: readonly string[];

  // R-06: Dados
  diceCount: number;
  diceSides: number;

  // R-07: Saída da base
  baseExitRollValues: readonly number[];

  // R-08: Jogadas extras e penalização por repetições
  extraTurnOnRollValues: readonly number[];
  extraTurnOnCapture: boolean;
  extraTurnOnGoal: boolean;
  maxConsecutiveBonusRolls: number;
  consecutiveRollPenalty: ConsecutiveRollPenaltyPolicy;

  // R-09 / R-10 / R-11: Casas seguras, capturas e barreiras
  safeCellPolicy: SafeCellPolicy;
  captureEnabled: boolean;
  captureMandatory: boolean;
  stackingPolicy: StackingPolicy;

  // R-12 / R-13: Obrigatoriedade de jogada, corredor final e chegada na META
  mandatoryMoveIfAvailable: boolean;
  requireCaptureBeforeCorridor: boolean;
  overshootPolicy: OvershootPolicy;

  // R-15 / R-16: Vitória e encerramento
  piecesRequiredToWin: number;
  finishMode: FinishModePolicy;

  // R-17..R-20: Temporizadores e reconexão (executados pelo servidor)
  turnTimeoutSeconds: number;
  maxConsecutiveTimeouts: number;
  reconnectGraceSeconds: number;
}

export const ALL_UNCONFIRMED_RULE_IDS = [
  'R-06',
  'R-07',
  'R-08',
  'R-09',
  'R-10',
  'R-11',
  'R-12',
  'R-13',
  'R-14',
  'R-15',
  'R-16',
  'R-17',
  'R-18',
  'R-19',
  'R-20',
] as const;

/**
 * Cria um template configurável explicitamente marcado como PENDENTE DE APROVAÇÃO DO PO.
 * Impede o uso acidental em produção enquanto o PO não confirmar formalmente as regras tradicionais.
 */
export function createPendingRuleSetConfig(
  overrides: Partial<Omit<RuleSetConfig, 'approvalStatus'>> = {},
): RuleSetConfig {
  return {
    rulesVersion: '0.3.0-pending-po',
    approvalStatus: 'PENDING_PO_APPROVAL',
    pendingRuleIds: [...ALL_UNCONFIRMED_RULE_IDS],
    diceCount: 1,
    diceSides: 6,
    baseExitRollValues: [6],
    extraTurnOnRollValues: [6],
    extraTurnOnCapture: false,
    extraTurnOnGoal: false,
    maxConsecutiveBonusRolls: 3,
    consecutiveRollPenalty: 'LOSE_TURN',
    safeCellPolicy: 'F_AND_FICHA',
    captureEnabled: true,
    captureMandatory: false,
    stackingPolicy: 'PROTECTED_PAIR',
    mandatoryMoveIfAvailable: true,
    requireCaptureBeforeCorridor: false,
    overshootPolicy: 'BLOCK_MOVE',
    piecesRequiredToWin: 4,
    finishMode: 'FIRST_WINNER_ENDS_GAME',
    turnTimeoutSeconds: 25,
    maxConsecutiveTimeouts: 3,
    reconnectGraceSeconds: 90,
    ...overrides,
  };
}

/**
 * Gate obrigatório de conformidade (ADR-008):
 * Bloqueia qualquer tentativa de usar um conjunto de regras não aprovado pelo PO em produção.
 */
export function assertRulesApprovedForProduction(config: RuleSetConfig): void {
  if (config.approvalStatus !== 'APPROVED_BY_PO' || config.pendingRuleIds.length > 0) {
    throw new Error(
      `Bloqueio de Governação (ADR-008): Regras tradicionais ainda pendentes de aprovação do Product Owner (${config.pendingRuleIds.join(', ')}).`,
    );
  }
}
