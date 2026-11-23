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

    // Passo 0 = F de saída e passo 75 = FICHA própria no sentido anti-horário
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.blue, 0), 10);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.blue, 75), 15);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.purple, 0), 70);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.purple, 75), 75);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.green, 0), 50);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.green, 75), 55);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.red, 0), 30);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.red, 75), 35);
    expect(BoardSpec.progressCenterInUnits(BoardPlayerColor.blue, 85), const Offset(12.0, 12.0));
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

  testWidgets('Ecrã de Partida renderiza tabuleiro oficial e exibe estado das regras configuráveis (Fase 3)', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: GameScreen(playerCount: 4)));
    expect(find.text('4J · 80 Casas (Anti-horário)'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);

    await tester.tap(find.byTooltip('Estado das Regras'));
    await tester.pumpAndSettle();
    expect(find.text('Motor de Jogo — Fase 3 (Configurável)'), findsOneWidget);
  });
}
