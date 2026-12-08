import 'package:material_ui/material_ui.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../lobby/lobby_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController(text: '923 456 789');
  final TextEditingController _otpController = TextEditingController(text: '482916');
  bool _otpSent = false;
  bool _loading = false;
  String? _errorText;
  String? _infoText;

  bool _isValidAngolaPhone(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\s\-().]'), '');
    return RegExp(r'^(\+244)?9\d{8}$').hasMatch(cleaned);
  }

  Future<void> _requestOtp() async {
    if (!_isValidAngolaPhone(_phoneController.text)) {
      setState(() => _errorText = 'Número angolano inválido. Use o formato 9XXXXXXXX.');
      return;
    }
    setState(() {
      _loading = true;
      _errorText = null;
      _infoText = null;
    });

    final res = await ApiClient.instance.requestOtp(_phoneController.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _otpSent = true;
      if (res.ok && res.devOtp != null) {
        _otpController.text = res.devOtp!;
        _infoText = 'Código OTP recebido do servidor.';
      } else if (!res.ok) {
        _infoText = 'Servidor offline — pode continuar em modo local com o código de demonstração.';
      }
    });
  }

  Future<void> _verifyOtp() async {
    if (_otpController.text.trim().length != 6) {
      setState(() => _errorText = 'Introduza o código OTP de 6 dígitos.');
      return;
    }
    setState(() => _loading = true);
    await ApiClient.instance.verifyOtp(_phoneController.text, _otpController.text.trim());
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LobbyScreen()),
    );
  }

  void _enterLocalImmediately() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LobbyScreen()),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 22),
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppColors.brandPrimary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    physics: const NeverScrollableScrollPhysics(),
                    children: const [
                      DecoratedBox(decoration: BoxDecoration(color: AppColors.boardBlue, borderRadius: BorderRadius.all(Radius.circular(6)))),
                      DecoratedBox(decoration: BoxDecoration(color: AppColors.boardRed, borderRadius: BorderRadius.all(Radius.circular(6)))),
                      DecoratedBox(decoration: BoxDecoration(color: AppColors.boardPurple, borderRadius: BorderRadius.all(Radius.circular(6)))),
                      DecoratedBox(decoration: BoxDecoration(color: AppColors.boardGreen, borderRadius: BorderRadius.all(Radius.circular(6)))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Não Te Errites',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 4),
              const Text(
                'O tradicional jogo angolano · 80 casas · 2 ou 4 jogadores',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 22),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_otpSent) ...[
                        const Text(
                          'Número de Telefone (Angola)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceCanvas,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.borderSubtle),
                              ),
                              child: const Text('AO +244', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                decoration: InputDecoration(
                                  hintText: '923 456 789',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: _loading ? null : _requestOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandAccent,
                            foregroundColor: AppColors.brandPrimary,
                          ),
                          child: Text(_loading ? 'A enviar...' : 'Receber Código SMS (OTP)'),
                        ),
                      ] else ...[
                        Text(
                          'Código OTP para +244 ${_phoneController.text}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 8),
                          decoration: InputDecoration(
                            hintText: '000000',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loading ? null : _verifyOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandPrimary,
                            foregroundColor: Colors.white,
                          ),
                          child: Text(_loading ? 'A validar...' : 'Confirmar e Entrar'),
                        ),
                        TextButton(
                          onPressed: () => setState(() => _otpSent = false),
                          child: const Text('Alterar número de telefone'),
                        ),
                      ],
                      if (_infoText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _infoText!,
                          style: const TextStyle(color: AppColors.boardBlueDark, fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                      if (_errorText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _errorText!,
                          style: const TextStyle(color: AppColors.statusError, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _enterLocalImmediately,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Jogar Agora (Modo Rápido vs IA / Local)'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Versão Jogável v0.8.0 · 100% Gratuita (MVP sem dinheiro real).',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
