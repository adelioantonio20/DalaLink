import 'package:material_ui/material_ui.dart';
import '../../core/config/board_spec.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _serverController;
  String? _serverStatus;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _serverController = TextEditingController(text: ApiClient.instance.baseUrl);
  }

  @override
  void dispose() {
    _serverController.dispose();
    super.dispose();
  }

  Future<void> _testServer() async {
    setState(() {
      _checking = true;
      ApiClient.instance.baseUrl = _serverController.text.trim();
    });
    final res = await ApiClient.instance.checkHealth();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _serverStatus = res.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil & Definições')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: ListTile(
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.boardBlue,
                child: Text('AM', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              title: Text('Adélio M.', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('+244 923 ••• 789 · Verificado por OTP'),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Ligação ao Servidor Multiplayer (Fase 4)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _serverController,
                    decoration: InputDecoration(
                      labelText: 'URL da API Backend',
                      hintText: 'http://192.168.1.10:3000/api/v1',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonal(
                    onPressed: _checking ? null : _testServer,
                    child: Text(_checking ? 'A verificar...' : 'Testar Ligação ao Servidor'),
                  ),
                  if (_serverStatus != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _serverStatus!,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Column(
              children: [
                ListTile(leading: Icon(Icons.volume_up_outlined), title: Text('Efeitos Sonoros'), trailing: Text('Ligado')),
                Divider(height: 1),
                ListTile(leading: Icon(Icons.notifications_outlined), title: Text('Notificações de Turno'), trailing: Text('Ligado')),
                Divider(height: 1),
                ListTile(leading: Icon(Icons.block_outlined), title: Text('Utilizadores Bloqueados'), trailing: Text('0')),
                Divider(height: 1),
                ListTile(leading: Icon(Icons.flag_outlined), title: Text('Denúncias e Suporte'), trailing: Icon(Icons.chevron_right)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Text(
              'Conformidade MVP (v0.6.0): Plataforma P2P recreativa sem dinheiro real (módulo financeiro activo: ${BoardSpec.financialModuleEnabled ? 'Sim' : 'Não'}).',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            icon: const Icon(Icons.logout, color: AppColors.statusError),
            label: const Text('Terminar Sessão', style: TextStyle(color: AppColors.statusError, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
