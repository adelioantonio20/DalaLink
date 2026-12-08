import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
import '../game/game_models.dart';
import '../game/game_screen.dart';
import '../matchmaking/matchmaking_screen.dart';
import '../profile/profile_screen.dart';
import '../ranking/ranking_screen.dart';
import '../rooms/room_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      _LobbyHomeView(
        onOpenRooms: () => setState(() => _tabIndex = 1),
        onOpenRanking: () => setState(() => _tabIndex = 2),
        onOpenProfile: () => setState(() => _tabIndex = 3),
      ),
      const RoomScreen(),
      const RankingScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: tabs[_tabIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Lobby'),
          NavigationDestination(icon: Icon(Icons.meeting_room_outlined), selectedIcon: Icon(Icons.meeting_room), label: 'Salas'),
          NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'Ranking'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}

class _LobbyHomeView extends StatelessWidget {
  const _LobbyHomeView({
    required this.onOpenRooms,
    required this.onOpenRanking,
    required this.onOpenProfile,
  });

  final VoidCallback onOpenRooms;
  final VoidCallback onOpenRanking;
  final VoidCallback onOpenProfile;

  void _launchMatch(BuildContext context, int playerCount, GameMatchMode mode) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(playerCount: playerCount, matchMode: mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          title: const Text('Não Te Errites', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Definições',
              onPressed: onOpenProfile,
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // CTA Principal 1: Jogar Agora vs IA (Bots) — 100% jogável offline!
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.brandPrimary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'JOGAR CONTRA IA (BOTS)',
                          style: TextStyle(color: AppColors.brandAccent, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.0),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.statusOnline.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Pronto a Jogar',
                            style: TextStyle(color: Colors.greenAccent, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Jogar Agora',
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Partida completa imediata no tabuleiro oficial de 80 casas',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _launchMatch(context, 2, GameMatchMode.vsBots),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.brandAccent,
                              foregroundColor: AppColors.brandPrimary,
                            ),
                            child: const Text('2 Jogadores'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _launchMatch(context, 4, GameMatchMode.vsBots),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.brandPrimary,
                            ),
                            child: const Text('4 Jogadores'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // CTA 2: Passa-e-Joga (Mesmo Telemóvel com amigos!)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.groups_rounded, color: AppColors.boardGreen),
                          SizedBox(width: 8),
                          Text(
                            'Passa-e-Joga (Mesmo Telemóvel)',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Jogue presencialmente com amigos sem precisar de internet',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.tonal(
                              onPressed: () => _launchMatch(context, 2, GameMatchMode.passAndPlay),
                              child: const Text('2 Amigos (Local)'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.tonal(
                              onPressed: () => _launchMatch(context, 4, GameMatchMode.passAndPlay),
                              child: const Text('4 Amigos (Local)'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Grid de acções Online / PRD 3.2
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.38,
                children: [
                  _ActionTile(
                    icon: Icons.add_box_rounded,
                    color: AppColors.boardBlue,
                    title: 'Criar Sala Online',
                    subtitle: 'Sala privada p/ amigos',
                    onTap: onOpenRooms,
                  ),
                  _ActionTile(
                    icon: Icons.public_rounded,
                    color: AppColors.boardRed,
                    title: 'Matchmaking P2P',
                    subtitle: 'Procurar online 2J/4J',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const MatchmakingScreen(playerCount: 4)),
                      );
                    },
                  ),
                  _ActionTile(
                    icon: Icons.share_rounded,
                    color: AppColors.boardPurple,
                    title: 'Convidar Amigos',
                    subtitle: 'Partilhar link / APK',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Link de convite: https://naoteerrites.ao/convite')),
                      );
                    },
                  ),
                  _ActionTile(
                    icon: Icons.emoji_events_rounded,
                    color: AppColors.brandAccent,
                    title: 'Classificação',
                    subtitle: 'Ranking e histórico',
                    onTap: onOpenRanking,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.boardBlueSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.boardBlue.withValues(alpha: 0.3)),
                ),
                child: const Text(
                  'Regras Oficiais v1.0 Activas: 80 casas anti-horário, sai com 6, F/FICHA seguras, jogada extra ao tirar 6 / erritar / chegar na META. 100% gratuito (MVP sem dinheiro real).',
                  style: TextStyle(fontSize: 12, color: AppColors.boardBlueDark, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 28),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                  Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
