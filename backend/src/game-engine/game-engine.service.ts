import { Injectable } from '@nestjs/common';
import { BOARD_SPEC } from './board-topology';
import { GameEngine } from './engine';
import { CryptoDiceRng } from './rng';
import {
  ALL_UNCONFIRMED_RULE_IDS,
  RuleSetConfig,
  assertRulesApprovedForProduction,
  createOfficialApprovedRuleSetConfig,
} from './rules.config';

@Injectable()
export class GameEngineService {
  readonly engine = new GameEngine();
  readonly serverRng = new CryptoDiceRng();
  private activeConfig: RuleSetConfig = createOfficialApprovedRuleSetConfig();

  getStatus() {
    return {
      engineVersion: '1.0.0-playable',
      boardSpec: {
        name: BOARD_SPEC.boardName,
        status: BOARD_SPEC.status,
        orientation: BOARD_SPEC.orientation.approvedMode,
        perimeterTrackLength: BOARD_SPEC.metrics.perimeterTrackLength,
        corridorLengthPerPlayer: BOARD_SPEC.metrics.corridorLengthPerPlayer,
        totalPieces: BOARD_SPEC.metrics.totalPieces,
      },
      rulesApprovalStatus: this.activeConfig.approvalStatus,
      rulesVersion: this.activeConfig.rulesVersion,
      pendingRuleIds: this.activeConfig.pendingRuleIds,
      configurableParameters: {
        diceCount: this.activeConfig.diceCount,
        diceSides: this.activeConfig.diceSides,
        baseExitRollValues: this.activeConfig.baseExitRollValues,
        extraTurnOnRollValues: this.activeConfig.extraTurnOnRollValues,
        extraTurnOnCapture: this.activeConfig.extraTurnOnCapture,
        extraTurnOnGoal: this.activeConfig.extraTurnOnGoal,
        maxConsecutiveBonusRolls: this.activeConfig.maxConsecutiveBonusRolls,
        consecutiveRollPenalty: this.activeConfig.consecutiveRollPenalty,
        safeCellPolicy: this.activeConfig.safeCellPolicy,
        captureEnabled: this.activeConfig.captureEnabled,
        captureMandatory: this.activeConfig.captureMandatory,
        stackingPolicy: this.activeConfig.stackingPolicy,
        requireCaptureBeforeCorridor: this.activeConfig.requireCaptureBeforeCorridor,
        overshootPolicy: this.activeConfig.overshootPolicy,
        piecesRequiredToWin: this.activeConfig.piecesRequiredToWin,
        finishMode: this.activeConfig.finishMode,
        turnTimeoutSeconds: this.activeConfig.turnTimeoutSeconds,
        reconnectGraceSeconds: this.activeConfig.reconnectGraceSeconds,
      },
      governanceNotice:
        'Regras oficiais v1.0.0-official-po formalmente aprovadas pelo Product Owner (2026-12-08).',
      allTrackedRuleIds: ALL_UNCONFIRMED_RULE_IDS,
    };
  }

  getActiveConfig(): RuleSetConfig {
    return this.activeConfig;
  }

  assertProductionReady(): void {
    assertRulesApprovedForProduction(this.activeConfig);
  }
}
