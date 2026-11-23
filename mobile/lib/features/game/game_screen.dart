import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../core/config/board_spec.dart';
import '../../core/theme/app_colors.dart';
import 'official_board_painter.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.playerCount});

  final int playerCount;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool _reconnecting = false;
  String? _reactionText;
  Timer? _simTimer;
  int? _previewProgress;
  final BoardPlayerColor _previewColor = BoardPlayerColor.blue;

  @override
  void dispose() {
    _simTimer?.cancel();
    super.dispose();
  }

  void _togglePathSimulation() {
    if (_simTimer != null) {
      _simTimer?.cancel();
      _simTimer = null;
      setState(() => _previewProgress = null);
      return;
    }

    setState(() => _previewProgress = 0);
    _simTimer = Timer.periodic(const Duration(milliseconds: 90), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final int next = (_previewProgress ?? 0) + 1;
      if (next > 85) {
        timer.cancel();
        _simTimer = null;
        setState(() {});
        return;
      }
      setState(() => _previewProgress = next);
    });
  }

  void _sendReaction(String text) {
    setState(() => _reactionText = text);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted && _reactionText == text) {
        setState(() => _reactionText = null);
      }
    });
  }

  void _showRulesStatusSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Motor de Jogo — Fase 3 (Configurável)',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: 8),
            Text(
              'Tabuleiro Oficial Aprovado: 80 casas (Disposição Original Anti-horário), 4 corredores individuais (1 a 9), 4 bases (Azul, Vermelho, Verde, Roxo), 16 peças e área central META.',
              style: TextStyle(fontSize: 13),
            ),
            SizedBox(height: 10),
            Text(
              'Regras Tradicionais (R-06 a R-20):',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 4),
            Text(
              'Condições de saída da base/FICHA, capturas, jogadas extras, barreiras e penalizações permanecem 100% configuráveis no servidor (RuleSetConfig) e PENDENTES DE APROVAÇÃO DO PRODUCT OWNER (ADR-008).',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            SizedBox(height: 10),
            Text(
              'Conformidade MVP: Sem apostas nem movimentação de dinheiro real.',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.boardBlueDark),
            ),
          ],
        ),
      ),
    );
  }

  String _stepDescription() {
    final p = _previewProgress;
    if (p == null) {
      return 'Fase 3 · Motor Configurável (Regras pendentes de PO)';
    }
    if (p == 0) return 'Percurso Oficial Azul: Casa F de saída (passo 0/85)';
    if (p == 75) return 'Percurso Oficial Azul: Entrada na FICHA (passo 75/85)';
    if (p >= 76 && p <= 84) {
      return 'Percurso Oficial Azul: Corredor casa ${p - 75} (passo $p/85)';
    }
    if (p >= 85) return 'Percurso Oficial Azul: Chegada na META! (85/85)';
    return 'Percurso Anti-horário (80 casas): passo $p/85';
  }

  @override
  Widget build(BuildContext context) {
    final bool isSimRunning = _simTimer != null;
    return Scaffold(
      backgroundColor: AppColors.brandPrimary,
      appBar: AppBar(
        title: Text('${widget.playerCount}J · 80 Casas (Anti-horário)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Estado das Regras',
            onPressed: _showRulesStatusSheet,
          ),
          TextButton(
            onPressed: () => setState(() => _reconnecting = !_reconnecting),
            child: Text(
              _reconnecting ? 'Restaurar' : 'Rede',
              style: const TextStyle(color: AppColors.brandAccent, fontWeight: FontWeight.w700),
            ),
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
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
              child: Row(
                children: [
                  const Expanded(
                    child: _PlayerHudCard(
                      initials: 'AM',
                      name: 'Tu (Azul)',
                      status: 'Turno · Servidor',
                      color: AppColors.boardBlue,
                      active: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PlayerHudCard(
                      initials: 'KP',
                      name: widget.playerCount == 4 ? 'Kiala (Vermelho)' : 'Livre (2J)',
                      status: widget.playerCount == 4 ? 'Online' : 'Inactivo',
                      color: AppColors.boardRed,
                      active: false,
                    ),
                  ),
                ],
              ),
            ),
            // Tabuleiro Oficial (Disposição Original Anti-horário — 60fps CustomPainter)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      AspectRatio(
                        aspectRatio: 1,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: OfficialBoardPainter(
                                previewColor: _previewProgress == null ? null : _previewColor,
                                previewProgress: _previewProgress,
                              ),
                              size: Size.infinite,
                            ),
                          ),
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
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: _PlayerHudCard(
                      initials: 'MC',
                      name: widget.playerCount == 4 ? 'Mauro (Roxo)' : 'Livre (2J)',
                      status: widget.playerCount == 4 ? 'Online' : 'Inactivo',
                      color: AppColors.boardPurple,
                      active: false,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: _PlayerHudCard(
                      initials: 'NS',
                      name: 'Nádia (Verde)',
                      status: 'Online',
                      color: AppColors.boardGreen,
                      active: false,
                    ),
                  ),
                ],
              ),
            ),
            // Barra de Controlo Fase 3 (Simulador de Volta Oficial + Reacções)
            Container(
              color: const Color(0xFF0B1120),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _stepDescription(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                            ),
                            const Text(
                              'Toque em (i) para ver regras configuráveis pendentes de aprovação.',
                              style: TextStyle(color: Colors.white60, fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _togglePathSimulation,
                        icon: Icon(isSimRunning ? Icons.stop_rounded : Icons.play_arrow_rounded),
                        label: Text(isSimRunning ? 'Parar' : 'Percurso'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(112, 48),
                          backgroundColor: AppColors.brandAccent,
                          foregroundColor: AppColors.brandPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final msg in const ['Não te errites!', 'Boa jogada!', 'Calma!', 'Quase!'])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ActionChip(
                              label: Text(msg, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              onPressed: () => _sendReaction(msg),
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
    required this.initials,
    required this.name,
    required this.status,
    required this.color,
    required this.active,
  });

  final String initials;
  final String name;
  final String status;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? AppColors.brandAccent : Colors.white12,
          width: active ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: color,
            child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                Text(
                  status,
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
