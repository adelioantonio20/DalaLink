import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';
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
              // Jogar Agora Card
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
                          'PARTIDA RÁPIDA P2P',
                          style: TextStyle(color: AppColors.brandAccent, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.0),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.statusOnline.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Online · Angola',
                            style: TextStyle(color: Colors.greenAccent, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Jogar Agora',
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Encontre adversários em partidas de 2 ou 4 jogadores',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => const MatchmakingScreen(playerCount: 2)),
                              );
                            },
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
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => const MatchmakingScreen(playerCount: 4)),
                              );
                            },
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
              const SizedBox(height: 16),
              // Grid de acções do PRD 3.2
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.35,
                children: [
                  _ActionTile(
                    icon: Icons.add_box_rounded,
                    color: AppColors.boardBlue,
                    title: 'Criar Sala',
                    subtitle: 'Sala privada p/ amigos',
                    onTap: onOpenRooms,
                  ),
                  _ActionTile(
                    icon: Icons.tag_rounded,
                    color: AppColors.boardGreen,
                    title: 'Entrar numa Sala',
                    subtitle: 'Por código ou link',
                    onTap: onOpenRooms,
                  ),
                  _ActionTile(
                    icon: Icons.share_rounded,
                    color: AppColors.boardPurple,
                    title: 'Convidar Amigos',
                    subtitle: 'WhatsApp / SMS',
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
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.boardBlueSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.boardBlue.withValues(alpha: 0.3)),
                ),
                child: const Text(
                  'MVP Social P2P: Tabuleiro tradicional angolano de 80 casas (Disposição Original Anti-horário). Todas as partidas são gratuitas, sem apostas nem dinheiro real.',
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
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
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
