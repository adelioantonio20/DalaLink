import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../game/game_screen.dart';

class MatchmakingScreen extends StatelessWidget {
  const MatchmakingScreen({super.key, required this.playerCount});

  final int playerCount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.brandPrimary,
      appBar: AppBar(
        title: Text('Matchmaking P2P · ${playerCount}J'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: SizedBox(
                width: 72,
                height: 72,
                child: CircularProgressIndicator(
                  strokeWidth: 6,
                  color: AppColors.brandAccent,
                ),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'A procurar adversários em Angola...',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Modalidade: $playerCount jogadores · Tabuleiro oficial 80 casas',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 36),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(builder: (_) => GameScreen(playerCount: playerCount)),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandAccent,
                foregroundColor: AppColors.brandPrimary,
              ),
              child: const Text('Entrar no Tabuleiro (Pré-visualização Fase 2)'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar Pesquisa', style: TextStyle(color: Colors.white70)),
            ),
          ],
        ),
      ),
    );
  }
}
