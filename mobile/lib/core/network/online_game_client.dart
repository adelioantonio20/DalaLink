import 'package:socket_io_client/socket_io_client.dart' as io;
import '../../features/game/game_models.dart';
import '../config/board_spec.dart';
import 'api_client.dart';

/// Cliente WebSocket em tempo real (/ws/game) para partidas multiplayer online P2P.
class OnlineGameClient {
  io.Socket? _socket;

  bool get isConnected => _socket?.connected ?? false;

  void connect({
    required String roomId,
    required void Function(bool connected) onConnectionChange,
    required void Function(LiveMatchState state) onStateUpdate,
    required void Function(String reactionText) onReaction,
    required void Function(String errorMessage) onError,
  }) {
    final token = ApiClient.instance.accessToken;
    if (token == null || token.isEmpty) {
      onError('Inicie sessão online com o servidor antes de abrir uma sala online.');
      return;
    }

    final url = '${ApiClient.instance.socketOrigin}/ws/game';
    final socket = io.io(
      url,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );
    _socket = socket;

    socket.onConnect((_) {
      onConnectionChange(true);
      socket.emit('room:join', {'roomId': roomId});
      socket.emit('room:ready', {'roomId': roomId, 'ready': true});
    });

    socket.onDisconnect((_) => onConnectionChange(false));

    socket.on('game:started', (data) {
      final parsed = _parseServerSnapshot(data);
      if (parsed != null) onStateUpdate(parsed);
    });

    socket.on('game:state_snapshot', (data) {
      final parsed = _parseServerSnapshot(data);
      if (parsed != null) onStateUpdate(parsed);
    });

    socket.on('game:move_applied', (data) {
      final parsed = _parseServerSnapshot(data);
      if (parsed != null) onStateUpdate(parsed);
    });

    socket.on('game:dice_rolled', (data) {
      if (data is Map && data['gameId'] is String) {
        socket.emit('game:sync_request', {'gameId': data['gameId']});
      }
    });

    socket.on('game:reaction', (data) {
      if (data is Map && data['reactionCode'] is String) {
        onReaction(data['reactionCode'] as String);
      }
    });

    socket.on('game:error', (data) {
      if (data is Map && data['message'] is String) {
        onError(data['message'] as String);
      }
    });
  }

  void rollDice(String gameId, int expectedSeq) {
    _socket?.emit('game:roll_dice', {'gameId': gameId, 'expectedSeq': expectedSeq});
  }

  void movePiece(String gameId, int pieceIndex, int expectedSeq) {
    _socket?.emit('game:move_piece', {
      'gameId': gameId,
      'pieceIndex': pieceIndex,
      'expectedSeq': expectedSeq,
    });
  }

  void sendReaction(String gameId, String code) {
    _socket?.emit('game:reaction', {'gameId': gameId, 'reactionCode': code});
  }

  void requestSync(String gameId, int lastSeenSeq) {
    _socket?.emit('game:sync_request', {'gameId': gameId, 'lastSeenSeq': lastSeenSeq});
  }

  void dispose() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  LiveMatchState? _parseServerSnapshot(dynamic raw) {
    if (raw is! Map) return null;
    final stateMap = raw['state'] is Map ? (raw['state'] as Map) : raw;
    final playersRaw = stateMap['players'];
    if (playersRaw is! List) return null;

    final players = playersRaw.map((pRaw) {
      final p = pRaw as Map;
      final color = _parseColor(p['color']?.toString() ?? 'BLUE');
      final piecesRaw = (p['pieces'] as List?) ?? const [];
      final pieces = piecesRaw.map((pcRaw) {
        final pc = pcRaw as Map;
        return LivePiece(
          pieceIndex: (pc['pieceIndex'] as num).toInt(),
          zone: _parseZone(pc['zone']?.toString() ?? 'BASE'),
          progress: (pc['progress'] as num).toInt(),
          trackIndex: pc['trackIndex'] == null ? null : (pc['trackIndex'] as num).toInt(),
        );
      }).toList();

      return LivePlayer(
        id: p['userId'].toString(),
        name: p['username']?.toString() ?? BoardSpec.labelPt(color),
        color: color,
        isBot: false,
        pieces: pieces,
        capturesCount: (p['capturesCount'] as num?)?.toInt() ?? 0,
        forfeited: p['status'] == 'FORFEITED',
      );
    }).toList();

    final legalMovesRaw = (stateMap['legalMoves'] as List?) ?? const [];
    final legalMoves = legalMovesRaw.map((mRaw) {
      final m = mRaw as Map;
      return LiveLegalMove(
        pieceIndex: (m['pieceIndex'] as num).toInt(),
        fromZone: _parseZone(m['fromZone']?.toString() ?? 'BASE'),
        fromProgress: (m['fromProgress'] as num).toInt(),
        toZone: _parseZone(m['toZone']?.toString() ?? 'PERIMETER'),
        toProgress: (m['toProgress'] as num).toInt(),
        toTrackIndex: m['toTrackIndex'] == null ? null : (m['toTrackIndex'] as num).toInt(),
        wouldCapture: m['wouldCapture'] == true,
      );
    }).toList();

    final turnIndex = (stateMap['turnIndex'] as num?)?.toInt() ?? 0;
    final phase = _parsePhase(stateMap['turnPhase']?.toString() ?? 'AWAITING_ROLL');
    final activeName = players.isNotEmpty ? players[turnIndex % players.length].name : '';

    return LiveMatchState(
      matchMode: GameMatchMode.online,
      gameId: stateMap['gameId']?.toString() ?? raw['gameId']?.toString(),
      players: players,
      turnIndex: turnIndex,
      turnPhase: phase,
      seq: (stateMap['seq'] as num?)?.toInt() ?? 1,
      lastDiceValue: (stateMap['lastDiceValue'] as num?)?.toInt(),
      legalMoves: legalMoves,
      winnerId: (stateMap['result'] is Map) ? (stateMap['result'] as Map)['winnerUserId']?.toString() : null,
      statusMessage: phase == LiveTurnPhase.finished
          ? 'Partida online concluída!'
          : 'Turno online de $activeName',
    );
  }

  BoardPlayerColor _parseColor(String raw) {
    switch (raw) {
      case 'RED':
        return BoardPlayerColor.red;
      case 'GREEN':
        return BoardPlayerColor.green;
      case 'PURPLE':
        return BoardPlayerColor.purple;
      default:
        return BoardPlayerColor.blue;
    }
  }

  LivePieceZone _parseZone(String raw) {
    switch (raw) {
      case 'PERIMETER':
        return LivePieceZone.perimeter;
      case 'CORRIDOR':
        return LivePieceZone.corridor;
      case 'GOAL':
        return LivePieceZone.goal;
      default:
        return LivePieceZone.base;
    }
  }

  LiveTurnPhase _parsePhase(String raw) {
    switch (raw) {
      case 'AWAITING_MOVE':
        return LiveTurnPhase.awaitingMove;
      case 'FINISHED':
        return LiveTurnPhase.finished;
      default:
        return LiveTurnPhase.awaitingRoll;
    }
  }
}
