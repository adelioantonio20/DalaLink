import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/config/board_spec.dart';
import '../../core/network/api_client.dart';
import '../../core/network/online_game_client.dart';
import '../../core/theme/app_colors.dart';
import 'game_models.dart';
import 'local_game_engine.dart';
import 'official_board_painter.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.playerCount,
    this.matchMode = GameMatchMode.vsBots,
    this.onlineRoomId,
    this.roomCode,
  });

  final int playerCount;
  final GameMatchMode matchMode;
  final String? onlineRoomId;
  final String? roomCode;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  final LocalGameEngine _localEngine = LocalGameEngine();
  OnlineGameClient? _onlineClient;

  late LiveMatchState _state;
  late final AnimationController _pulseController;

  bool _reconnecting = false;
  bool _isDiceRolling = false;
  int _rollingFace = 1;
  String? _reactionText;
  Timer? _botTimer;
  Timer? _diceAnimTimer;
  bool _victoryShown = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _initMatch();
  }

  void _initMatch() {
    _botTimer?.cancel();
    _diceAnimTimer?.cancel();
    _victoryShown = false;

    _state = LocalGameEngine.createMatch(
      playerCount: widget.playerCount,
      matchMode: widget.matchMode,
      humanName: ApiClient.instance.currentUsername,
    );

    if (widget.matchMode == GameMatchMode.online && widget.onlineRoomId != null) {
      _onlineClient?.dispose();
      _onlineClient = OnlineGameClient()
        ..connect(
          roomId: widget.onlineRoomId!,
          onConnectionChange: (connected) {
            if (!mounted) return;
            setState(() => _reconnecting = !connected);
          },
          onStateUpdate: (serverState) {
            if (!mounted) return;
            setState(() => _state = serverState);
            _checkVictoryDialog();
          },
          onReaction: (code) => _showReactionToast(code),
          onError: (msg) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
          },
        );
    } else {
      _scheduleBotIfNeeded();
    }
  }

  @override
  void dispose() {
    _botTimer?.cancel();
    _diceAnimTimer?.cancel();
    _onlineClient?.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  bool get _canHumanInteract {
    if (_reconnecting || _isDiceRolling) return false;
    if (_state.turnPhase == LiveTurnPhase.finished) return false;
    if (_state.activePlayer.isBot) return false;
    if (widget.matchMode == GameMatchMode.online) {
      return _state.activePlayer.id == ApiClient.instance.currentUserId;
    }
    return true;
  }

  void _onRollDicePressed() {
    if (!_canHumanInteract || _state.turnPhase != LiveTurnPhase.awaitingRoll) return;
    HapticFeedback.mediumImpact();

    if (widget.matchMode == GameMatchMode.online && _state.gameId != null) {
      _onlineClient?.rollDice(_state.gameId!, _state.seq);
      return;
    }

    // Pequena animação táctil do dado (240ms) antes de aplicar o resultado
    setState(() => _isDiceRolling = true);
    int ticks = 0;
    _diceAnimTimer?.cancel();
    _diceAnimTimer = Timer.periodic(const Duration(milliseconds: 55), (timer) {
      ticks += 1;
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (ticks < 4) {
        setState(() => _rollingFace = (ticks * 2) % 6 + 1);
        return;
      }
      timer.cancel();
      final next = _localEngine.rollDice(_state);
      setState(() {
        _isDiceRolling = false;
        _state = next;
      });
      _scheduleBotIfNeeded();
    });
  }

  void _onSelectPiece(int pieceIndex) {
    if (!_canHumanInteract || _state.turnPhase != LiveTurnPhase.awaitingMove) return;
    if (!_state.legalMoves.any((m) => m.pieceIndex == pieceIndex)) return;

    if (widget.matchMode == GameMatchMode.online && _state.gameId != null) {
      HapticFeedback.lightImpact();
      _onlineClient?.movePiece(_state.gameId!, pieceIndex, _state.seq);
      return;
    }

    final outcome = _localEngine.applyMove(_state, pieceIndex);
    if (outcome.won) {
      HapticFeedback.heavyImpact();
    } else if (outcome.captured || outcome.reachedGoal) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }

    setState(() => _state = outcome.state);
    _checkVictoryDialog();
    _scheduleBotIfNeeded();
  }

  void _scheduleBotIfNeeded() {
    _botTimer?.cancel();
    if (widget.matchMode != GameMatchMode.vsBots) return;
    if (_state.turnPhase == LiveTurnPhase.finished) return;
    if (!_state.activePlayer.isBot) return;

    _botTimer = Timer(const Duration(milliseconds: 550), () {
      if (!mounted) return;
      if (_state.turnPhase == LiveTurnPhase.awaitingRoll) {
        final rolled = _localEngine.rollDice(_state);
        setState(() => _state = rolled);
        _scheduleBotIfNeeded();
      } else if (_state.turnPhase == LiveTurnPhase.awaitingMove) {
        final chosenPiece = _localEngine.chooseBestBotMove(_state);
        final outcome = _localEngine.applyMove(_state, chosenPiece);
        setState(() => _state = outcome.state);
        _checkVictoryDialog();
        _scheduleBotIfNeeded();
      }
    });
  }

  void _checkVictoryDialog() {
    if (_state.turnPhase != LiveTurnPhase.finished || _victoryShown) return;
    _victoryShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.emoji_events_rounded, color: AppColors.brandAccent, size: 28),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Partida Concluída!',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _state.statusMessage,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 12),
                ..._state.placements.map(
                  (pl) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: BoardSpec.primaryColor(pl.color),
                      child: Text(
                        '${pl.rank}º',
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                    title: Text(pl.playerName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    trailing: Text(
                      '${pl.piecesInGoal}/4 META',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Voltar ao Lobby'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(_initMatch);
              },
              child: const Text('Jogar Novamente'),
            ),
          ],
        ),
      );
    });
  }

  void _showReactionToast(String text) {
    if (!mounted) return;
    setState(() => _reactionText = text);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted && _reactionText == text) {
        setState(() => _reactionText = null);
      }
    });
  }

  void _sendReaction(String label, String code) {
    _showReactionToast(label);
    if (widget.matchMode == GameMatchMode.online && _state.gameId != null) {
      _onlineClient?.sendReaction(_state.gameId!, code);
    }
  }

  void _showOfficialRulesSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Regras Oficiais — Não Te Errites (v1.0)',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: 8),
            Text(
              '• Tabuleiro oficial de 80 casas (Disposição Original Anti-horário) + corredores finais 1 a 9 + META.\n'
              '• 1 dado (1–6): só sai da base ao tirar 6.\n'
              '• Jogada extra ao tirar 6, ao comer peça adversária («erritar») ou ao colocar peça na META. Três 6 seguidos perde a vez.\n'
              '• Casas F (8) e FICHA (4) são seguras. 2 peças da mesma cor na mesma casa protegem-se sem bloquear passagem.\n'
              '• Entrada livre no corredor 1–9. Chegada na META exige número exacto.\n'
              '• Vence o primeiro jogador a colocar as 4 peças na META.',
              style: TextStyle(fontSize: 12.5, height: 1.45),
            ),
            SizedBox(height: 10),
            Text(
              'MVP Social P2P (100% gratuito · sem apostas nem dinheiro real).',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.boardBlueDark),
            ),
          ],
        ),
      ),
    );
  }

  LivePlayer? _playerForColor(BoardPlayerColor color) {
    for (final p in _state.players) {
      if (p.color == color) return p;
    }
    return null;
  }

  String _modeLabel() {
    switch (widget.matchMode) {
      case GameMatchMode.vsBots:
        return '${widget.playerCount}J · vs IA';
      case GameMatchMode.passAndPlay:
        return '${widget.playerCount}J · Passa-e-Joga';
      case GameMatchMode.online:
        return '${widget.playerCount}J · Online ${widget.roomCode ?? ''}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final LivePlayer active = _state.activePlayer;
    final Set<int> movableSet = (_state.turnPhase == LiveTurnPhase.awaitingMove && _canHumanInteract)
        ? _state.legalMoves.map((m) => m.pieceIndex).toSet()
        : const {};

    final int? shownDice = _isDiceRolling ? _rollingFace : _state.lastDiceValue;

    return Scaffold(
      backgroundColor: AppColors.brandPrimary,
      appBar: AppBar(
        title: Text(_modeLabel(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reiniciar Partida',
            onPressed: () => setState(_initMatch),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Regras Oficiais',
            onPressed: _showOfficialRulesSheet,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_reconnecting)
              Container(
                width: double.infinity,
                color: AppColors.statusReconnecting,
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                child: const Text(
                  'Ligação instável — A reconectar ao servidor e sincronizar estado...',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.brandPrimary, fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            // Jogadores Topo (Azul + Vermelho)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 5),
              child: Row(
                children: [
                  Expanded(
                    child: _PlayerHudCard(
                      player: _playerForColor(BoardPlayerColor.blue),
                      fallbackColor: BoardPlayerColor.blue,
                      active: active.color == BoardPlayerColor.blue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PlayerHudCard(
                      player: _playerForColor(BoardPlayerColor.red),
                      fallbackColor: BoardPlayerColor.red,
                      active: active.color == BoardPlayerColor.red,
                    ),
                  ),
                ],
              ),
            ),
            // Tabuleiro Oficial Interactivo (Toque directo nas peças!)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      AspectRatio(
                        aspectRatio: 1,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final double side = constraints.biggest.shortestSide;
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapUp: (details) {
                                final hit = OfficialBoardPainter.hitTestLegalPiece(
                                  state: _state,
                                  localTapPx: details.localPosition,
                                  boardSidePx: side,
                                );
                                if (hit != null) {
                                  _onSelectPiece(hit);
                                } else if (_canHumanInteract &&
                                    _state.turnPhase == LiveTurnPhase.awaitingMove &&
                                    _state.legalMoves.length == 1) {
                                  _onSelectPiece(_state.legalMoves.first.pieceIndex);
                                }
                              },
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (_, _) => RepaintBoundary(
                                    child: CustomPaint(
                                      painter: OfficialBoardPainter(
                                        matchState: _state,
                                        highlightedPieceIndices: movableSet,
                                        pulseValue: _pulseController.value,
                                      ),
                                      size: Size.square(side),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      if (_reactionText != null)
                        Positioned(
                          top: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.brandPrimary.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.brandAccent),
                            ),
                            child: Text(
                              _reactionText!,
                              style: const TextStyle(color: AppColors.brandAccent, fontWeight: FontWeight.w800, fontSize: 12),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            // Jogadores Base (Roxo + Verde)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 5, 10, 6),
              child: Row(
                children: [
                  Expanded(
                    child: _PlayerHudCard(
                      player: _playerForColor(BoardPlayerColor.purple),
                      fallbackColor: BoardPlayerColor.purple,
                      active: active.color == BoardPlayerColor.purple,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PlayerHudCard(
                      player: _playerForColor(BoardPlayerColor.green),
                      fallbackColor: BoardPlayerColor.green,
                      active: active.color == BoardPlayerColor.green,
                    ),
                  ),
                ],
              ),
            ),
            // Barra de Acção: Mensagem + Seletor Rápido de Peças + Dado + Reacções
            Container(
              color: const Color(0xFF0B1120),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_canHumanInteract &&
                      _state.turnPhase == LiveTurnPhase.awaitingMove &&
                      _state.legalMoves.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _state.legalMoves.map((m) {
                            final String tag = m.toZone == LivePieceZone.goal
                                ? ' · META!'
                                : (m.wouldCapture
                                    ? ' · ERRITAR!'
                                    : (m.fromZone == LivePieceZone.base ? ' · Sair' : ''));
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilledButton(
                                onPressed: () => _onSelectPiece(m.pieceIndex),
                                style: FilledButton.styleFrom(
                                  backgroundColor: BoardSpec.primaryColor(active.color),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                child: Text(
                                  'Peça ${m.pieceIndex + 1}$tag',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _state.statusMessage,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5),
                            ),
                            Text(
                              'Turno #${_state.totalTurns + 1} · ${active.piecesInGoal}/4 na META',
                              style: const TextStyle(color: Colors.white60, fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: (_canHumanInteract && _state.turnPhase == LiveTurnPhase.awaitingRoll)
                            ? _onRollDicePressed
                            : null,
                        icon: Icon(
                          _isDiceRolling ? Icons.autorenew_rounded : Icons.casino_rounded,
                          size: 22,
                        ),
                        label: Text(
                          shownDice == null ? 'Lançar' : 'Dado: $shownDice',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                        ),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(122, 50),
                          backgroundColor: AppColors.brandAccent,
                          foregroundColor: AppColors.brandPrimary,
                          disabledBackgroundColor: Colors.white12,
                          disabledForegroundColor: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final item in const [
                          ('Não te errites! 😄', 'NAO_TE_ERRITES'),
                          ('Boa jogada! 👏', 'BOA_JOGADA'),
                          ('Calma! 😅', 'CALMA'),
                          ('Quase! 🔥', 'QUASE'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(item.$1, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              onPressed: () => _sendReaction(item.$1, item.$2),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerHudCard extends StatelessWidget {
  const _PlayerHudCard({
    required this.player,
    required this.fallbackColor,
    required this.active,
  });

  final LivePlayer? player;
  final BoardPlayerColor fallbackColor;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final Color color = BoardSpec.primaryColor(fallbackColor);
    final String title = player?.name ?? 'Livre (2J)';
    final String subtitle = player == null
        ? 'Inactivo'
        : (active ? 'A jogar · ${player!.piecesInGoal}/4 META' : '${player!.piecesInGoal}/4 META · ${player!.capturesCount} cap.');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: active ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? AppColors.brandAccent : Colors.white12,
          width: active ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: color,
            child: Text(
              player == null ? '-' : '${player!.piecesInGoal}',
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
                Text(
                  subtitle,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: active ? AppColors.brandAccent : Colors.white60,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
