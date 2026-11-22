import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import 'official_board_painter.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.playerCount});

  final int playerCount;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final math.Random _demoRandom = math.Random();
  bool _reconnecting = false;
  int? _lastDemoRoll;
  String? _reactionText;

  void _rollDemoIntent() {
    if (_reconnecting) return;
    setState(() {
      _lastDemoRoll = _demoRandom.nextInt(6) + 1;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.brandPrimary,
      appBar: AppBar(
        title: Text('${widget.playerCount}J · Tabuleiro Oficial (80 Casas)'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _reconnecting = !_reconnecting),
            child: Text(
              _reconnecting ? 'Restaurar' : 'Testar Rede',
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
                      status: 'Sua vez · 25s',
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
                          child: const RepaintBoundary(
                            child: CustomPaint(
                              painter: OfficialBoardPainter(),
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
            // Barra de Dado + Reacções Rápidas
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
                              _lastDemoRoll == null
                                  ? 'Fundação Fase 2 · Tabuleiro Anti-horário'
                                  : 'Pré-visualização Dado: $_lastDemoRoll',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                            const Text(
                              'Regras dinâmicas configuráveis entram na Fase 3 (Motor de Jogo).',
                              style: TextStyle(color: Colors.white60, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: _rollDemoIntent,
                        icon: const Icon(Icons.casino_rounded),
                        label: Text(_lastDemoRoll == null ? 'Dado' : '$_lastDemoRoll'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(104, 48),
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
