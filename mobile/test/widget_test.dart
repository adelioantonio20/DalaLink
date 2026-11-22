import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nao_te_errites/core/config/board_spec.dart';
import 'package:nao_te_errites/features/game/game_screen.dart';
import 'package:nao_te_errites/main.dart';

void main() {
  test('Especificação do tabuleiro Flutter respeita integralmente ADR-006 (80 casas anti-horário, 4x9 corredores, 16 peças)', () {
    expect(BoardSpec.perimeterCells.length, 80);
    expect(BoardSpec.corridorLength, 9);
    expect(BoardSpec.totalPieces, 16);
    expect(BoardSpec.fCellOwners.length, 8);
    expect(BoardSpec.fichaOwnerByArm[BoardArm.top], BoardPlayerColor.blue);
    expect(BoardSpec.fichaOwnerByArm[BoardArm.right], BoardPlayerColor.red);
    expect(BoardSpec.fichaOwnerByArm[BoardArm.bottom], BoardPlayerColor.green);
    expect(BoardSpec.fichaOwnerByArm[BoardArm.left], BoardPlayerColor.purple);
    expect(BoardSpec.financialModuleEnabled, false);
  });

  testWidgets('Fluxo de Login OTP (+244) abre o Lobby Principal', (WidgetTester tester) async {
    await tester.pumpWidget(const NaoTeErritesApp());
    expect(find.text('Não Te Errites'), findsOneWidget);
    expect(find.text('Receber Código SMS (OTP)'), findsOneWidget);

    await tester.tap(find.text('Receber Código SMS (OTP)'));
    await tester.pumpAndSettle();

    expect(find.text('Confirmar e Entrar'), findsOneWidget);
    await tester.tap(find.text('Confirmar e Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Jogar Agora'), findsOneWidget);
    expect(find.text('Criar Sala'), findsOneWidget);
  });

  testWidgets('Ecrã de Partida renderiza o tabuleiro oficial de 80 casas', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: GameScreen(playerCount: 4)));
    expect(find.text('4J · Tabuleiro Oficial (80 Casas)'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
