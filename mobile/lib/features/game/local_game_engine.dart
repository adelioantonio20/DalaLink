import 'dart:math' as math;
import '../../core/config/board_spec.dart';
import 'game_models.dart';

/// Motor de jogo local fiel às regras oficiais aprovadas pelo Product Owner (v1.0.0-official-po):
/// - Tabuleiro de 80 casas (Disposição Original Anti-horário) + corredores finais 1..9 + META (passo 85)
/// - 1 dado (1..6), saída da base apenas com 6
/// - Jogada extra ao tirar 6, ao capturar ("erritar") ou ao chegar à META; três 6 seguidos perde a vez
/// - Casas F (8) e FICHA (4) são seguras; 2+ peças iguais protegem-se sem bloquear passagem
/// - Entrada livre no corredor 1..9; chegada exacta na META; em 4J termina no 1.º vencedor
class LocalGameEngine {
  LocalGameEngine({math.Random? random}) : _random = random ?? math.Random.secure();

  final math.Random _random;

  static const Set<int> _safeTrackIndices = {
    0, 10, 20, 30, 40, 50, 60, 70, // 8 casas F
    15, 35, 55, 75, // 4 casas FICHA
  };

  static LiveMatchState createMatch({
    required int playerCount,
    required GameMatchMode matchMode,
    String humanName = 'Tu',
  }) {
    final bool isTwo = playerCount == 2;
    // 2J: cantos opostos (Azul vs Verde) | 4J: ordem anti-horária (Azul -> Roxo -> Verde -> Vermelho)
    final List<BoardPlayerColor> colors = isTwo
        ? const [BoardPlayerColor.blue, BoardPlayerColor.green]
        : const [
            BoardPlayerColor.blue,
            BoardPlayerColor.purple,
            BoardPlayerColor.green,
            BoardPlayerColor.red,
          ];

    final List<String> botNames = const ['Bot Roxo', 'Bot Verde', 'Bot Vermelho'];

    final List<LivePlayer> players = List.generate(colors.length, (i) {
      final color = colors[i];
      final bool isBot = matchMode == GameMatchMode.vsBots && i > 0;
      String name;
      if (i == 0) {
        name = matchMode == GameMatchMode.passAndPlay ? 'Jogador 1 (Azul)' : '$humanName (Azul)';
      } else if (isBot) {
        name = isTwo ? 'Bot Verde' : botNames[i - 1];
      } else {
        name = 'Jogador ${i + 1} (${BoardSpec.labelPt(color)})';
      }

      return LivePlayer(
        id: 'p_$i',
        name: name,
        color: color,
        isBot: isBot,
        pieces: List.generate(
          BoardSpec.piecesPerPlayer,
          (pieceIndex) => LivePiece(
            pieceIndex: pieceIndex,
            zone: LivePieceZone.base,
            progress: -1,
            trackIndex: null,
          ),
        ),
      );
    });

    return LiveMatchState(
      matchMode: matchMode,
      players: players,
      turnIndex: 0,
      turnPhase: LiveTurnPhase.awaitingRoll,
      seq: 1,
      statusMessage: 'Vez de ${players[0].name} — lance o dado!',
    );
  }

  LiveMatchState rollDice(LiveMatchState state, {int? forcedRoll}) {
    if (state.turnPhase != LiveTurnPhase.awaitingRoll) return state;

    final int dice = forcedRoll ?? (_random.nextInt(6) + 1);
    final LivePlayer actor = state.activePlayer;
    final int nextConsecutiveSixes = dice == 6 ? state.consecutiveSixes + 1 : 0;

    // Regra aprovada R-08: três 6 consecutivos perde a vez
    if (dice == 6 && nextConsecutiveSixes >= 3) {
      final int nextTurn = _nextActiveTurn(state.players, state.turnIndex);
      return state.copyWith(
        seq: state.seq + 1,
        lastDiceValue: dice,
        consecutiveSixes: 0,
        legalMoves: const [],
        turnPhase: LiveTurnPhase.awaitingRoll,
        turnIndex: nextTurn,
        totalTurns: state.totalTurns + 1,
        statusMessage: 'Três 6 seguidos! ${actor.name} perdeu a vez → ${state.players[nextTurn].name}',
      );
    }

    final List<LiveLegalMove> legalMoves = computeLegalMoves(state, actor, dice);
    if (legalMoves.isEmpty) {
      final int nextTurn = _nextActiveTurn(state.players, state.turnIndex);
      return state.copyWith(
        seq: state.seq + 1,
        lastDiceValue: dice,
        consecutiveSixes: 0,
        legalMoves: const [],
        turnPhase: LiveTurnPhase.awaitingRoll,
        turnIndex: nextTurn,
        totalTurns: state.totalTurns + 1,
        statusMessage: '${actor.name} tirou $dice (sem jogadas) → ${state.players[nextTurn].name}',
      );
    }

    return state.copyWith(
      seq: state.seq + 1,
      lastDiceValue: dice,
      consecutiveSixes: nextConsecutiveSixes,
      legalMoves: legalMoves,
      turnPhase: LiveTurnPhase.awaitingMove,
      statusMessage: actor.isBot
          ? '${actor.name} tirou $dice e está a jogar...'
          : '${actor.name} tirou $dice! Toque numa peça destacada.',
    );
  }

  ({LiveMatchState state, bool captured, bool reachedGoal, bool won}) applyMove(
    LiveMatchState state,
    int pieceIndex,
  ) {
    if (state.turnPhase != LiveTurnPhase.awaitingMove) {
      return (state: state, captured: false, reachedGoal: false, won: false);
    }

    final LiveLegalMove? chosen = state.legalMoves
        .cast<LiveLegalMove?>()
        .firstWhere((m) => m?.pieceIndex == pieceIndex, orElse: () => null);
    if (chosen == null) {
      return (state: state, captured: false, reachedGoal: false, won: false);
    }

    final int dice = state.lastDiceValue ?? 1;
    final List<LivePlayer> updatedPlayers = List<LivePlayer>.from(state.players);
    final LivePlayer actor = updatedPlayers[state.turnIndex];

    final List<LivePiece> actorPieces = List<LivePiece>.from(actor.pieces);
    actorPieces[pieceIndex] = actorPieces[pieceIndex].copyWith(
      zone: chosen.toZone,
      progress: chosen.toProgress,
      trackIndex: chosen.toTrackIndex,
      clearTrackIndex: chosen.toTrackIndex == null,
    );

    int capturesAdded = 0;
    String? capturedVictimName;

    // Captura («Erritar») em casa normal não segura e sem par protegido
    if (chosen.toZone == LivePieceZone.perimeter &&
        chosen.toTrackIndex != null &&
        _canCaptureAtTrack(updatedPlayers, actor.id, chosen.toTrackIndex!)) {
      for (int i = 0; i < updatedPlayers.length; i++) {
        if (updatedPlayers[i].id == actor.id || updatedPlayers[i].forfeited) continue;
        final oppPieces = List<LivePiece>.from(updatedPlayers[i].pieces);
        bool modified = false;
        for (int j = 0; j < oppPieces.length; j++) {
          if (oppPieces[j].zone == LivePieceZone.perimeter &&
              oppPieces[j].trackIndex == chosen.toTrackIndex) {
            oppPieces[j] = oppPieces[j].copyWith(
              zone: LivePieceZone.base,
              progress: -1,
              clearTrackIndex: true,
            );
            capturesAdded += 1;
            capturedVictimName = updatedPlayers[i].name;
            modified = true;
          }
        }
        if (modified) {
          updatedPlayers[i] = updatedPlayers[i].copyWith(pieces: oppPieces);
        }
      }
    }

    updatedPlayers[state.turnIndex] = actor.copyWith(
      pieces: actorPieces,
      capturesCount: actor.capturesCount + capturesAdded,
    );

    final LivePlayer updatedActor = updatedPlayers[state.turnIndex];
    final bool captured = capturesAdded > 0;
    final bool reachedGoal = chosen.toZone == LivePieceZone.goal;

    // Condição de vitória: 4 peças na META
    if (updatedActor.piecesInGoal >= BoardSpec.piecesPerPlayer) {
      final placements = _buildPlacements(updatedPlayers, updatedActor.id);
      return (
        state: state.copyWith(
          players: updatedPlayers,
          seq: state.seq + 1,
          turnPhase: LiveTurnPhase.finished,
          legalMoves: const [],
          winnerId: updatedActor.id,
          placements: placements,
          totalTurns: state.totalTurns + 1,
          statusMessage: 'VITÓRIA! ${updatedActor.name} colocou as 4 peças na META!',
        ),
        captured: captured,
        reachedGoal: reachedGoal,
        won: true,
      );
    }

    // Regra aprovada R-08: jogada extra ao tirar 6, capturar ou chegar à META
    final bool extraTurn = dice == 6 || captured || reachedGoal;
    final int nextTurn = extraTurn ? state.turnIndex : _nextActiveTurn(updatedPlayers, state.turnIndex);

    String msg;
    if (captured) {
      msg = 'ERRITOU $capturedVictimName! ${updatedActor.name} ganha +1 jogada!';
    } else if (reachedGoal) {
      msg = 'PEÇA NA META! ${updatedActor.name} ganha +1 jogada!';
    } else if (dice == 6) {
      msg = 'Tirou 6! ${updatedActor.name} joga novamente!';
    } else {
      msg = 'Vez de ${updatedPlayers[nextTurn].name} — lance o dado!';
    }

    return (
      state: state.copyWith(
        players: updatedPlayers,
        seq: state.seq + 1,
        turnIndex: nextTurn,
        turnPhase: LiveTurnPhase.awaitingRoll,
        consecutiveSixes: extraTurn ? state.consecutiveSixes : 0,
        legalMoves: const [],
        totalTurns: state.totalTurns + 1,
        statusMessage: msg,
      ),
      captured: captured,
      reachedGoal: reachedGoal,
      won: false,
    );
  }

  /// Heurística inteligente para Bots IA (modo Jogar vs IA).
  int chooseBestBotMove(LiveMatchState state) {
    final moves = state.legalMoves;
    if (moves.length == 1) return moves.first.pieceIndex;

    LiveLegalMove best = moves.first;
    int bestScore = -9999;

    for (final m in moves) {
      int score = 0;
      if (m.toZone == LivePieceZone.goal) score += 1000;
      if (m.wouldCapture) score += 600;
      if (m.fromZone == LivePieceZone.base) score += 350;
      if (m.toZone == LivePieceZone.corridor) score += 280;
      if (m.toTrackIndex != null && _safeTrackIndices.contains(m.toTrackIndex)) score += 140;
      score += m.toProgress * 2;
      if (score > bestScore) {
        bestScore = score;
        best = m;
      }
    }
    return best.pieceIndex;
  }

  List<LiveLegalMove> computeLegalMoves(
    LiveMatchState state,
    LivePlayer player,
    int diceValue,
  ) {
    final List<LiveLegalMove> moves = [];

    for (final piece in player.pieces) {
      if (piece.zone == LivePieceZone.goal) continue;

      if (piece.zone == LivePieceZone.base) {
        if (diceValue != 6) continue;
        final int startTrack = BoardSpec.progressToTrackIndex(player.color, 0)!;
        moves.add(
          LiveLegalMove(
            pieceIndex: piece.pieceIndex,
            fromZone: LivePieceZone.base,
            fromProgress: -1,
            toZone: LivePieceZone.perimeter,
            toProgress: 0,
            toTrackIndex: startTrack,
            wouldCapture: _canCaptureAtTrack(state.players, player.id, startTrack),
          ),
        );
        continue;
      }

      final int targetProgress = piece.progress + diceValue;
      // Chegada exacta na META (passo 85)
      if (targetProgress > 85) continue;

      final LivePieceZone toZone = _zoneForProgress(targetProgress);
      final int? toTrack = toZone == LivePieceZone.perimeter
          ? BoardSpec.progressToTrackIndex(player.color, targetProgress)
          : null;

      moves.add(
        LiveLegalMove(
          pieceIndex: piece.pieceIndex,
          fromZone: piece.zone,
          fromProgress: piece.progress,
          toZone: toZone,
          toProgress: targetProgress,
          toTrackIndex: toTrack,
          wouldCapture: toTrack != null && _canCaptureAtTrack(state.players, player.id, toTrack),
        ),
      );
    }

    return moves;
  }

  bool _canCaptureAtTrack(List<LivePlayer> players, String actorId, int trackIndex) {
    if (_safeTrackIndices.contains(trackIndex)) return false;

    final Map<String, int> oppCounts = {};
    for (final p in players) {
      if (p.id == actorId || p.forfeited) continue;
      for (final pc in p.pieces) {
        if (pc.zone == LivePieceZone.perimeter && pc.trackIndex == trackIndex) {
          oppCounts[p.id] = (oppCounts[p.id] ?? 0) + 1;
        }
      }
    }
    if (oppCounts.isEmpty) return false;
    // Regra aprovada R-11: 2+ peças iguais protegem-se
    if (oppCounts.values.any((c) => c >= 2)) return false;
    return true;
  }

  LivePieceZone _zoneForProgress(int progress) {
    if (progress < 0) return LivePieceZone.base;
    if (progress <= 75) return LivePieceZone.perimeter;
    if (progress < 85) return LivePieceZone.corridor;
    return LivePieceZone.goal;
  }

  int _nextActiveTurn(List<LivePlayer> players, int current) {
    for (int offset = 1; offset <= players.length; offset++) {
      final idx = (current + offset) % players.length;
      if (!players[idx].forfeited) return idx;
    }
    return current;
  }

  List<LivePlacement> _buildPlacements(List<LivePlayer> players, String winnerId) {
    final sorted = List<LivePlayer>.from(players)
      ..sort((a, b) {
        if (a.id == winnerId) return -1;
        if (b.id == winnerId) return 1;
        if (a.piecesInGoal != b.piecesInGoal) return b.piecesInGoal.compareTo(a.piecesInGoal);
        return b.totalProgress.compareTo(a.totalProgress);
      });

    return List.generate(sorted.length, (i) {
      final p = sorted[i];
      return LivePlacement(
        rank: i + 1,
        playerId: p.id,
        playerName: p.name,
        color: p.color,
        piecesInGoal: p.piecesInGoal,
        totalProgress: p.totalProgress,
      );
    });
  }
}
