import 'package:material_ui/material_ui.dart';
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
  String? _errorText;

  bool _isValidAngolaPhone(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\s\-().]'), '');
    return RegExp(r'^(\+244)?9\d{8}$').hasMatch(cleaned);
  }

  void _requestOtp() {
    if (!_isValidAngolaPhone(_phoneController.text)) {
      setState(() {
        _errorText = 'Número angolano inválido. Use o formato 9XXXXXXXX.';
      });
      return;
    }
    setState(() {
      _errorText = null;
      _otpSent = true;
    });
  }

  void _verifyOtp() {
    if (_otpController.text.trim().length != 6) {
      setState(() {
        _errorText = 'Introduza o código OTP de 6 dígitos.';
      });
      return;
    }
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
              const SizedBox(height: 28),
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
              const SizedBox(height: 16),
              const Text(
                'Não Te Errites',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'O tradicional jogo angolano online · 2 ou 4 jogadores',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 28),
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
                              child: const Text(
                                'AO +244',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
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
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _requestOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandAccent,
                            foregroundColor: AppColors.brandPrimary,
                          ),
                          child: const Text('Receber Código SMS (OTP)'),
                        ),
                      ] else ...[
                        Text(
                          'Código OTP enviado para +244 ${_phoneController.text}',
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
                          onPressed: _verifyOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandPrimary,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Confirmar e Entrar'),
                        ),
                        TextButton(
                          onPressed: () => setState(() => _otpSent = false),
                          child: const Text('Alterar número de telefone'),
                        ),
                      ],
                      if (_errorText != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _errorText!,
                          style: const TextStyle(color: AppColors.statusError, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Plataforma P2P gratuita (MVP) · Sem apostas nem dinheiro real.',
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
