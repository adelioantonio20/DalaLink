import 'package:material_ui/material_ui.dart';
import '../../core/config/board_spec.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../game/game_models.dart';
import '../game/game_screen.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final TextEditingController _joinCodeController = TextEditingController();
  int _playerCount = 4;
  String _roomCode = 'NTE-482';
  String? _onlineRoomId;
  bool _busy = false;

  @override
  void dispose() {
    _joinCodeController.dispose();
    super.dispose();
  }

  Future<void> _createOnlineRoom() async {
    setState(() => _busy = true);
    final res = await ApiClient.instance.createRoom(_playerCount);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (res.ok && res.roomCode != null) {
        _roomCode = res.roomCode!;
        _onlineRoomId = res.roomId;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
  }

  Future<void> _joinOnlineRoom() async {
    final code = _joinCodeController.text.trim();
    if (code.isEmpty) return;
    setState(() => _busy = true);
    final res = await ApiClient.instance.joinRoom(code);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (res.ok && res.roomCode != null) {
        _roomCode = res.roomCode!;
        _onlineRoomId = res.roomId;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
    if (res.ok && res.roomId != null) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GameScreen(
            playerCount: _playerCount,
            matchMode: GameMatchMode.online,
            onlineRoomId: res.roomId,
            roomCode: res.roomCode,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<({String name, BoardPlayerColor color})> seats = _playerCount == 2
        ? const [
            (name: 'Tu (Azul)', color: BoardPlayerColor.blue),
            (name: 'Adversário (Verde)', color: BoardPlayerColor.green),
          ]
        : const [
            (name: 'Tu (Azul)', color: BoardPlayerColor.blue),
            (name: 'Jogador 2 (Roxo)', color: BoardPlayerColor.purple),
            (name: 'Jogador 3 (Verde)', color: BoardPlayerColor.green),
            (name: 'Jogador 4 (Vermelho)', color: BoardPlayerColor.red),
          ];

    return Scaffold(
      appBar: AppBar(title: Text('Salas · $_roomCode')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Modalidade da Partida', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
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
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Entrar numa Sala Online por Código', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _joinCodeController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            hintText: 'Ex.: NTE-482',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _busy ? null : _joinOnlineRoom,
                        child: const Text('Entrar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _createOnlineRoom,
                    icon: const Icon(Icons.cloud_outlined),
                    label: Text(_busy ? 'A ligar...' : 'Criar Sala Online no Servidor'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Lugares na Mesa (Ordem Anti-horário)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...seats.map(
            (s) => Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  backgroundColor: BoardSpec.primaryColor(s.color),
                  child: const Icon(Icons.person, color: Colors.white, size: 18),
                ),
                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                subtitle: Text('Cor: ${BoardSpec.labelPt(s.color)}'),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              final mode = _onlineRoomId != null ? GameMatchMode.online : GameMatchMode.vsBots;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GameScreen(
                    playerCount: _playerCount,
                    matchMode: mode,
                    onlineRoomId: _onlineRoomId,
                    roomCode: _roomCode,
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandAccent,
              foregroundColor: AppColors.brandPrimary,
            ),
            child: Text(_onlineRoomId != null ? 'Iniciar Partida Online ($_roomCode)' : 'Iniciar Partida Agora vs IA'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GameScreen(
                    playerCount: _playerCount,
                    matchMode: GameMatchMode.passAndPlay,
                  ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: const Text('Iniciar em Passa-e-Joga (Mesmo Telemóvel)'),
          ),
        ],
      ),
    );
  }
}
