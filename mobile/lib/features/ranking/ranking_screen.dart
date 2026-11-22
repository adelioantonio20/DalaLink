import 'package:material_ui/material_ui.dart';
import '../../core/theme/app_colors.dart';

class RankingScreen extends StatelessWidget {
  const RankingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Classificação & Histórico')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text('Classificação Nacional (Angola)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(leading: CircleAvatar(backgroundColor: AppColors.brandAccent, child: Text('1')), title: Text('Nádia S.'), trailing: Text('1.420 pts')),
                Divider(height: 1),
                ListTile(leading: CircleAvatar(child: Text('2')), title: Text('Kiala P.'), trailing: Text('1.355 pts')),
                Divider(height: 1),
                ListTile(leading: CircleAvatar(backgroundColor: AppColors.boardBlue, child: Text('18', style: TextStyle(color: Colors.white))), title: Text('Tu (Adélio M.)'), trailing: Text('1.140 pts')),
              ],
            ),
          ),
          SizedBox(height: 18),
          Text('Histórico Recente', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(Icons.history_rounded, color: AppColors.boardGreen),
              title: Text('Partida de 4 Jogadores · Sala Privada'),
              subtitle: Text('Registo automático após integração Fase 4'),
              trailing: Text('1.º Lugar', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.boardGreen)),
            ),
          ),
        ],
      ),
    );
  }
}
