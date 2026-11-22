import 'package:material_ui/material_ui.dart';
import '../../core/config/board_spec.dart';
import '../../core/theme/app_colors.dart';
import '../game/game_screen.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  int _playerCount = 4;
  bool _isReady = true;

  @override
  Widget build(BuildContext context) {
    final List<({String name, BoardPlayerColor color, bool ready})> players = _playerCount == 2
        ? [
            (name: 'Tu (Anfitrião)', color: BoardPlayerColor.blue, ready: _isReady),
            (name: 'Nádia S.', color: BoardPlayerColor.green, ready: true),
          ]
        : [
            (name: 'Tu (Anfitrião)', color: BoardPlayerColor.blue, ready: _isReady),
            (name: 'Kiala P.', color: BoardPlayerColor.red, ready: true),
            (name: 'Nádia S.', color: BoardPlayerColor.green, ready: true),
            (name: 'Mauro C.', color: BoardPlayerColor.purple, ready: true),
          ];

    return Scaffold(
      appBar: AppBar(title: const Text('Sala Privada · NTE-482')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Modalidade', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment<int>(value: 2, label: Text('2 Jogadores')),
                      ButtonSegment<int>(value: 4, label: Text('4 Jogadores')),
                    ],
                    selected: {_playerCount},
                    onSelectionChanged: (s) => setState(() => _playerCount = s.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: const Text('Código da Sala', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              subtitle: const Text('NTE-482', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2)),
              trailing: FilledButton.tonal(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Convite pronto: https://naoteerrites.ao/sala/NTE-482')),
                  );
                },
                child: const Text('Partilhar'),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text('Participantes na Mesa', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...players.map(
            (p) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: BoardSpec.primaryColor(p.color),
                  child: const Icon(Icons.person, color: Colors.white, size: 18),
                ),
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                subtitle: Text('Cor: ${BoardSpec.labelPt(p.color)}'),
                trailing: Chip(
                  label: Text(p.ready ? 'Pronto' : 'A aguardar'),
                  backgroundColor: p.ready ? AppColors.boardGreenSoft : Colors.amber.shade100,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            value: _isReady,
            onChanged: (v) => setState(() => _isReady = v),
            title: const Text('Estou pronto para jogar', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => GameScreen(playerCount: _playerCount)),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandAccent,
              foregroundColor: AppColors.brandPrimary,
            ),
            child: const Text('Abrir Tabuleiro Oficial (Partida)'),
          ),
        ],
      ),
    );
  }
}
