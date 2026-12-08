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

  Future<void> _openReportDialog() async {
    String selectedCategory = 'BUG';
    final TextEditingController descController = TextEditingController();

    final bool? submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Denúncia / Reportar Problema', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Categoria', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'BUG', child: Text('Erro técnico / Bug')),
                    DropdownMenuItem(value: 'CHEATING_SUSPICION', child: Text('Suspeita de batota')),
                    DropdownMenuItem(value: 'INTENTIONAL_ABANDON', child: Text('Abandono intencional')),
                    DropdownMenuItem(value: 'ABUSE', child: Text('Comportamento abusivo')),
                    DropdownMenuItem(value: 'OTHER', child: Text('Outro')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedCategory = v ?? 'BUG'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Descrição',
                    hintText: 'Descreva brevemente o ocorrido...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Enviar'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true && descController.text.trim().length >= 5) {
      final res = await ApiClient.instance.submitReport(
        category: selectedCategory,
        description: descController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
      }
    }
    descController.dispose();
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
                    'Ligação ao Servidor Multiplayer',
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
          Card(
            child: Column(
              children: [
                const ListTile(leading: Icon(Icons.volume_up_outlined), title: Text('Efeitos Sonoros'), trailing: Text('Ligado')),
                const Divider(height: 1),
                const ListTile(leading: Icon(Icons.notifications_outlined), title: Text('Notificações de Turno'), trailing: Text('Ligado')),
                const Divider(height: 1),
                const ListTile(leading: Icon(Icons.block_outlined), title: Text('Utilizadores Bloqueados'), trailing: Text('0')),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.flag_outlined, color: AppColors.boardBlue),
                  title: const Text('Denúncias e Suporte', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Reportar erro ou comportamento para a moderação'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _openReportDialog,
                ),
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
              'Conformidade MVP (v0.8.0 · Regras Oficiais v1.0): Plataforma P2P recreativa sem dinheiro real (módulo financeiro activo: ${BoardSpec.financialModuleEnabled ? 'Sim' : 'Não'}).',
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
