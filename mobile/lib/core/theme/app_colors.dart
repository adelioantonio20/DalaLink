import 'package:material_ui/material_ui.dart';

/// Paleta oficial do Design System — Não Te Errites (Fase 1 / ADR-006).
class AppColors {
  const AppColors._();

  // Cores oficiais das 4 áreas do tabuleiro (aprovadas pelo PO)
  static const Color boardBlue = Color(0xFF0284C7);
  static const Color boardBlueSoft = Color(0xFFE0F2FE);
  static const Color boardBlueDark = Color(0xFF0369A1);

  static const Color boardRed = Color(0xFFDC2626);
  static const Color boardRedSoft = Color(0xFFFEE2E2);
  static const Color boardRedDark = Color(0xFF991B1B);

  static const Color boardGreen = Color(0xFF16A34A);
  static const Color boardGreenSoft = Color(0xFFDCFCE7);
  static const Color boardGreenDark = Color(0xFF166534);

  static const Color boardPurple = Color(0xFF7E22CE);
  static const Color boardPurpleSoft = Color(0xFFF3E8FF);
  static const Color boardPurpleDark = Color(0xFF581C87);

  // Marca e UI
  static const Color brandPrimary = Color(0xFF0F172A);
  static const Color brandAccent = Color(0xFFF59E0B);
  static const Color brandAccentPressed = Color(0xFFD97706);

  static const Color surfaceCanvas = Color(0xFFF8FAFC);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceBoardFrame = Color(0xFF111827);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color borderSubtle = Color(0xFFE2E8F0);

  static const Color statusOnline = Color(0xFF16A34A);
  static const Color statusReconnecting = Color(0xFFF59E0B);
  static const Color statusError = Color(0xFFDC2626);
}
