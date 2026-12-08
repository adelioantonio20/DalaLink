import '../../core/config/board_spec.dart';

enum GameMatchMode { vsBots, passAndPlay, online }

enum LivePieceZone { base, perimeter, corridor, goal }

enum LiveTurnPhase { awaitingRoll, awaitingMove, finished }

class LivePiece {
  const LivePiece({
    required this.pieceIndex,
    required this.zone,
    required this.progress,
    required this.trackIndex,
  });

  final int pieceIndex;
  final LivePieceZone zone;
  final int progress; // -1 = base, 0..75 = perimeter, 76..84 = corridor, 85 = goal
  final int? trackIndex;

  LivePiece copyWith({
    LivePieceZone? zone,
    int? progress,
    int? trackIndex,
    bool clearTrackIndex = false,
  }) {
    return LivePiece(
      pieceIndex: pieceIndex,
      zone: zone ?? this.zone,
      progress: progress ?? this.progress,
      trackIndex: clearTrackIndex ? null : (trackIndex ?? this.trackIndex),
    );
  }
}

class LivePlayer {
  const LivePlayer({
    required this.id,
    required this.name,
    required this.color,
    required this.isBot,
    required this.pieces,
    this.capturesCount = 0,
    this.forfeited = false,
  });

  final String id;
  final String name;
  final BoardPlayerColor color;
  final bool isBot;
  final List<LivePiece> pieces;
  final int capturesCount;
  final bool forfeited;

  int get piecesInGoal => pieces.where((p) => p.zone == LivePieceZone.goal).length;

  int get totalProgress =>
      pieces.fold<int>(0, (sum, p) => sum + (p.progress > 0 ? p.progress : 0));

  LivePlayer copyWith({
    List<LivePiece>? pieces,
    int? capturesCount,
    bool? forfeited,
  }) {
    return LivePlayer(
      id: id,
      name: name,
      color: color,
      isBot: isBot,
      pieces: pieces ?? this.pieces,
      capturesCount: capturesCount ?? this.capturesCount,
      forfeited: forfeited ?? this.forfeited,
    );
  }
}

class LiveLegalMove {
  const LiveLegalMove({
    required this.pieceIndex,
    required this.fromZone,
    required this.fromProgress,
    required this.toZone,
    required this.toProgress,
    required this.toTrackIndex,
    required this.wouldCapture,
  });

  final int pieceIndex;
  final LivePieceZone fromZone;
  final int fromProgress;
  final LivePieceZone toZone;
  final int toProgress;
  final int? toTrackIndex;
  final bool wouldCapture;
}

class LivePlacement {
  const LivePlacement({
    required this.rank,
    required this.playerId,
    required this.playerName,
    required this.color,
    required this.piecesInGoal,
    required this.totalProgress,
  });

  final int rank;
  final String playerId;
  final String playerName;
  final BoardPlayerColor color;
  final int piecesInGoal;
  final int totalProgress;
}

class LiveMatchState {
  const LiveMatchState({
    required this.matchMode,
    required this.players,
    required this.turnIndex,
    required this.turnPhase,
    required this.seq,
    this.gameId,
    this.lastDiceValue,
    this.consecutiveSixes = 0,
    this.legalMoves = const [],
    this.statusMessage = 'Toque no dado para começar!',
    this.winnerId,
    this.placements = const [],
    this.totalTurns = 0,
  });

  final GameMatchMode matchMode;
  final List<LivePlayer> players;
  final int turnIndex;
  final LiveTurnPhase turnPhase;
  final int seq;
  final String? gameId;
  final int? lastDiceValue;
  final int consecutiveSixes;
  final List<LiveLegalMove> legalMoves;
  final String statusMessage;
  final String? winnerId;
  final List<LivePlacement> placements;
  final int totalTurns;

  LivePlayer get activePlayer => players[turnIndex];

  LiveMatchState copyWith({
    List<LivePlayer>? players,
    int? turnIndex,
    LiveTurnPhase? turnPhase,
    int? seq,
    String? gameId,
    int? lastDiceValue,
    int? consecutiveSixes,
    List<LiveLegalMove>? legalMoves,
    String? statusMessage,
    String? winnerId,
    List<LivePlacement>? placements,
    int? totalTurns,
  }) {
    return LiveMatchState(
      matchMode: matchMode,
      players: players ?? this.players,
      turnIndex: turnIndex ?? this.turnIndex,
      turnPhase: turnPhase ?? this.turnPhase,
      seq: seq ?? this.seq,
      gameId: gameId ?? this.gameId,
      lastDiceValue: lastDiceValue ?? this.lastDiceValue,
      consecutiveSixes: consecutiveSixes ?? this.consecutiveSixes,
      legalMoves: legalMoves ?? this.legalMoves,
      statusMessage: statusMessage ?? this.statusMessage,
      winnerId: winnerId ?? this.winnerId,
      placements: placements ?? this.placements,
      totalTurns: totalTurns ?? this.totalTurns,
    );
  }
}
