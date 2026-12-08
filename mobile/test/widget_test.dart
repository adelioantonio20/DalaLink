import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nao_te_errites/core/config/board_spec.dart';
import 'package:nao_te_errites/features/game/game_models.dart';
import 'package:nao_te_errites/features/game/game_screen.dart';
import 'package:nao_te_errites/features/game/local_game_engine.dart';
import 'package:nao_te_errites/main.dart';

void main() {
  test('Especificação do tabuleiro Flutter respeita ADR-006 (80 casas anti-horário, 4x9 corredores, 16 peças)', () {
    expect(BoardSpec.perimeterCells.length, 80);
    expect(BoardSpec.corridorLength, 9);
    expect(BoardSpec.totalPieces, 16);
    expect(BoardSpec.fCellOwners.length, 8);
    expect(BoardSpec.financialModuleEnabled, false);

    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.blue, 0), 10);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.blue, 75), 15);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.purple, 0), 70);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.purple, 75), 75);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.green, 0), 50);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.green, 75), 55);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.red, 0), 30);
    expect(BoardSpec.progressToTrackIndex(BoardPlayerColor.red, 75), 35);
  });

  test('LocalGameEngine cumpre regras oficiais v1.0.0-official-po (sai com 6, 3x6 perde vez, erritar + jogada extra, vitória completa)', () {
    final engine = LocalGameEngine(random: math.Random(42));
    var state = LocalGameEngine.createMatch(playerCount: 2, matchMode: GameMatchMode.passAndPlay);

    // Sem tirar 6 não sai da base -> passa a vez para Verde
    state = engine.rollDice(state, forcedRoll: 4);
    expect(state.turnIndex, 1);
    expect(state.turnPhase, LiveTurnPhase.awaitingRoll);

    // Verde tira 6 -> 4 peças elegíveis para sair da base
    state = engine.rollDice(state, forcedRoll: 6);
    expect(state.turnPhase, LiveTurnPhase.awaitingMove);
    expect(state.legalMoves.length, 4);

    // Move peça 0 -> sai na casa F do Verde (trackIndex 50) e ganha jogada extra por ter tirado 6!
    var res = engine.applyMove(state, 0);
    state = res.state;
    expect(state.players[1].pieces[0].trackIndex, 50);
    expect(state.turnIndex, 1);

    // 2.º seis consecutivo -> move peça 0 para progresso 6 (trackIndex 44)
    state = engine.rollDice(state, forcedRoll: 6);
    state = engine.applyMove(state, 0).state;
    expect(state.turnIndex, 1);

    // 3.º seis consecutivo -> perde a vez e passa para Azul!
    state = engine.rollDice(state, forcedRoll: 6);
    expect(state.turnIndex, 0);
    expect(state.turnPhase, LiveTurnPhase.awaitingRoll);

    // Simula partida completa de 4 jogadores até vitória garantida
    var sim = LocalGameEngine.createMatch(playerCount: 4, matchMode: GameMatchMode.vsBots);
    int steps = 0;
    while (sim.turnPhase != LiveTurnPhase.finished && steps < 5000) {
      steps++;
      sim = engine.rollDice(sim);
      if (sim.turnPhase == LiveTurnPhase.awaitingMove) {
        final piece = engine.chooseBestBotMove(sim);
        sim = engine.applyMove(sim, piece).state;
      }
    }
    expect(sim.turnPhase, LiveTurnPhase.finished);
    expect(sim.winnerId, isNotNull);
    expect(sim.placements.length, 4);
    expect(sim.placements.first.piecesInGoal, 4);
  });

  testWidgets('Ecrã de Login permite entrada rápida no Lobby e arranque de partida jogável', (WidgetTester tester) async {
    await tester.pumpWidget(const NaoTeErritesApp());
    expect(find.text('Não Te Errites'), findsOneWidget);

    await tester.tap(find.text('Jogar Agora (Modo Rápido vs IA / Local)'));
    await tester.pumpAndSettle();

    expect(find.text('Jogar Agora'), findsOneWidget);
    expect(find.text('Passa-e-Joga (Mesmo Telemóvel)'), findsOneWidget);
  });

  testWidgets('Ecrã de Partida jogável lança o dado e exibe folha de Regras Oficiais', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: GameScreen(playerCount: 4, matchMode: GameMatchMode.passAndPlay)));
    expect(find.text('4J · Passa-e-Joga'), findsOneWidget);
    expect(find.text('Lançar'), findsOneWidget);

    await tester.tap(find.byTooltip('Regras Oficiais'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Regras Oficiais — Não Te Errites (v1.0)'), findsOneWidget);
  });
}
