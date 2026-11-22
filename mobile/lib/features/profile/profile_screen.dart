import 'package:material_ui/material_ui.dart';
import '../../core/config/board_spec.dart';
import '../../core/theme/app_colors.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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
              'Conformidade MVP: Plataforma P2P recreativa sem dinheiro real (módulo financeiro activo: ${BoardSpec.financialModuleEnabled ? 'Sim' : 'Não'}).',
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
