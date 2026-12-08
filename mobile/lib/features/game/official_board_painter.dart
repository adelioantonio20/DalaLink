import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/config/board_spec.dart';
import '../../core/theme/app_colors.dart';
import 'game_models.dart';

/// Renderizador interactivo de alta performance (60fps) do Tabuleiro Oficial do Não Te Errites
/// (Disposição Original Anti-horário, 80 casas, 4 corredores 1..9, 16 peças vivas + destaques de jogada legal).
class OfficialBoardPainter extends CustomPainter {
  const OfficialBoardPainter({
    this.matchState,
    this.highlightedPieceIndices = const {},
    this.pulseValue = 0.0,
  });

  final LiveMatchState? matchState;
  final Set<int> highlightedPieceIndices;
  final double pulseValue;

  static Offset baseCornerUnits(BoardPlayerColor color) {
    switch (color) {
      case BoardPlayerColor.blue:
        return const Offset(0, 0);
      case BoardPlayerColor.red:
        return const Offset(15, 0);
      case BoardPlayerColor.green:
        return const Offset(15, 15);
      case BoardPlayerColor.purple:
        return const Offset(0, 15);
    }
  }

  static Offset baseSlotCenterInUnits(BoardPlayerColor color, int pieceIndex) {
    final origin = baseCornerUnits(color);
    final center = Offset(origin.dx + 4.5, origin.dy + 4.5);
    const List<Offset> offsets = [
      Offset(-1.65, -0.55),
      Offset(1.65, -0.55),
      Offset(-1.65, 1.95),
      Offset(1.65, 1.95),
    ];
    return center + offsets[pieceIndex % 4];
  }

  static Offset goalSlotCenterInUnits(BoardPlayerColor color, int pieceIndex) {
    // Organiza as peças chegadas dentro do triângulo colorido respectivo na META (10..14, 10..14)
    final double spread = (pieceIndex - 1.5) * 0.52;
    switch (color) {
      case BoardPlayerColor.blue: // Braço superior
        return Offset(12.0 + spread, 10.65);
      case BoardPlayerColor.red: // Braço direito
        return Offset(13.35, 12.0 + spread);
      case BoardPlayerColor.green: // Braço inferior
        return Offset(12.0 + spread, 13.35);
      case BoardPlayerColor.purple: // Braço esquerdo
        return Offset(10.65, 12.0 + spread);
    }
  }

  /// Calcula o centro exacto (em unidades 0..24) de uma peça viva para desenho e detecção de toque.
  static Offset pieceCenterInUnits(
    LiveMatchState state,
    LivePlayer player,
    LivePiece piece,
  ) {
    if (piece.zone == LivePieceZone.base) {
      return baseSlotCenterInUnits(player.color, piece.pieceIndex);
    }
    if (piece.zone == LivePieceZone.goal) {
      return goalSlotCenterInUnits(player.color, piece.pieceIndex);
    }

    final Offset baseCenter = BoardSpec.progressCenterInUnits(player.color, piece.progress);

    // Pequeno desfasamento se várias peças partilharem a mesma casa
    final List<({String pid, int idx})> sameCell = [];
    for (final p in state.players) {
      for (final pc in p.pieces) {
        if (piece.zone == LivePieceZone.perimeter &&
            pc.zone == LivePieceZone.perimeter &&
            pc.trackIndex == piece.trackIndex) {
          sameCell.add((pid: p.id, idx: pc.pieceIndex));
        } else if (piece.zone == LivePieceZone.corridor &&
            p.id == player.id &&
            pc.zone == LivePieceZone.corridor &&
            pc.progress == piece.progress) {
          sameCell.add((pid: p.id, idx: pc.pieceIndex));
        }
      }
    }

    if (sameCell.length <= 1) return baseCenter;

    final int rank = sameCell.indexWhere((e) => e.pid == player.id && e.idx == piece.pieceIndex);
    const List<Offset> microOffsets = [
      Offset(-0.24, -0.20),
      Offset(0.24, 0.20),
      Offset(0.24, -0.20),
      Offset(-0.24, 0.20),
    ];
    return baseCenter + microOffsets[rank % microOffsets.length];
  }

  /// Hit-test amigável ao toque para seleccionar uma peça legal no tabuleiro.
  static int? hitTestLegalPiece({
    required LiveMatchState state,
    required Offset localTapPx,
    required double boardSidePx,
  }) {
    if (state.turnPhase != LiveTurnPhase.awaitingMove || state.legalMoves.isEmpty) {
      return null;
    }
    final double u = boardSidePx / BoardSpec.gridUnits;
    final LivePlayer active = state.activePlayer;
    final double maxDistPx = math.max(36.0, u * 1.45);

    int? bestPiece;
    double bestDist = double.infinity;

    for (final move in state.legalMoves) {
      final piece = active.pieces[move.pieceIndex];
      final unitPos = pieceCenterInUnits(state, active, piece);
      final pxPos = Offset(unitPos.dx * u, unitPos.dy * u);
      final double d = (pxPos - localTapPx).distance;
      if (d <= maxDistPx && d < bestDist) {
        bestDist = d;
        bestPiece = move.pieceIndex;
      }
    }
    return bestPiece;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double side = math.min(size.width, size.height);
    final double u = side / BoardSpec.gridUnits;

    final Paint borderPaint = Paint()
      ..color = AppColors.surfaceBoardFrame
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, u * 0.08);

    canvas.drawRect(Rect.fromLTWH(0, 0, side, side), Paint()..color = Colors.white);

    // 1. As 4 Bases (9x9 unidades cada)
    _drawBase(canvas, u, 0, 0, BoardPlayerColor.blue, borderPaint);
    _drawBase(canvas, u, 15, 0, BoardPlayerColor.red, borderPaint);
    _drawBase(canvas, u, 15, 15, BoardPlayerColor.green, borderPaint);
    _drawBase(canvas, u, 0, 15, BoardPlayerColor.purple, borderPaint);

    // 2. As 80 casas do percurso principal
    for (final cell in BoardSpec.perimeterCells) {
      final Rect rect = Rect.fromLTWH(cell.gx * u, cell.gy * u, cell.gw * u, cell.gh * u);
      Color fillColor = Colors.white;
      Color textColor = AppColors.surfaceBoardFrame;

      if (cell.isFicha && cell.arm != null) {
        final owner = BoardSpec.fichaOwnerByArm[cell.arm]!;
        fillColor = BoardSpec.primaryColor(owner);
        textColor = Colors.white;
      } else if (BoardSpec.fCellOwners.containsKey(cell.cwIndex)) {
        final owner = BoardSpec.fCellOwners[cell.cwIndex]!;
        fillColor = BoardSpec.primaryColor(owner);
        textColor = Colors.white;
      }

      canvas.drawRect(rect, Paint()..color = fillColor);
      canvas.drawRect(rect, borderPaint);

      final String label = BoardSpec.trackLabel(cell);
      final bool rotateVertical = cell.isFicha && cell.gh > cell.gw;
      final double angle = rotateVertical
          ? (cell.arm == BoardArm.left ? -math.pi / 2 : math.pi / 2)
          : 0.0;

      _drawCenteredText(
        canvas,
        label,
        rect.center,
        fontSize: cell.isFicha ? u * 0.56 : u * 0.44,
        color: textColor,
        angle: angle,
      );
    }

    // 3. Os 4 corredores finais individuais (1 a 9)
    for (final arm in BoardArm.values) {
      final owner = BoardSpec.fichaOwnerByArm[arm]!;
      final fill = BoardSpec.softColor(owner);
      final dark = BoardSpec.darkColor(owner);
      final accent = BoardSpec.primaryColor(owner);

      for (final cell in BoardSpec.corridorCells(arm)) {
        final Rect rect = Rect.fromLTWH(cell.gx * u, cell.gy * u, cell.gw * u, cell.gh * u);
        canvas.drawRect(rect, Paint()..color = fill);

        final Paint barPaint = Paint()..color = accent;
        if (rect.width > rect.height) {
          final double bw = u * 0.20;
          canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, bw, rect.height), barPaint);
          canvas.drawRect(Rect.fromLTWH(rect.right - bw, rect.top, bw, rect.height), barPaint);
        } else {
          final double bh = u * 0.20;
          canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, rect.width, bh), barPaint);
          canvas.drawRect(Rect.fromLTWH(rect.left, rect.bottom - bh, rect.width, bh), barPaint);
        }

        canvas.drawRect(rect, borderPaint);
        _drawCenteredText(canvas, '${cell.step}', rect.center, fontSize: u * 0.52, color: dark);
      }
    }

    // 4. Área Central (META — 4x4 unidades)
    final Rect centerRect = Rect.fromLTWH(10 * u, 10 * u, 4 * u, 4 * u);
    final Offset mid = centerRect.center;
    canvas.drawRect(centerRect, Paint()..color = Colors.white);

    _drawGoalTriangle(canvas, centerRect.topLeft, centerRect.topRight, mid,
        BoardSpec.primaryColor(BoardSpec.fichaOwnerByArm[BoardArm.top]!), borderPaint);
    _drawGoalTriangle(canvas, centerRect.topRight, centerRect.bottomRight, mid,
        BoardSpec.primaryColor(BoardSpec.fichaOwnerByArm[BoardArm.right]!), borderPaint);
    _drawGoalTriangle(canvas, centerRect.bottomRight, centerRect.bottomLeft, mid,
        BoardSpec.primaryColor(BoardSpec.fichaOwnerByArm[BoardArm.bottom]!), borderPaint);
    _drawGoalTriangle(canvas, centerRect.bottomLeft, centerRect.topLeft, mid,
        BoardSpec.primaryColor(BoardSpec.fichaOwnerByArm[BoardArm.left]!), borderPaint);

    canvas.drawRect(centerRect, borderPaint);

    final double medalRadius = u * 0.88;
    canvas.drawCircle(mid, medalRadius, Paint()..color = AppColors.surfaceBoardFrame);
    canvas.drawCircle(
      mid,
      medalRadius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 0.12,
    );
    _drawCenteredText(canvas, 'META', mid, fontSize: u * 0.40, color: Colors.white);

    // 5. Desenhar marcadores de destino das jogadas legais + todas as peças vivas!
    final state = matchState;
    if (state != null) {
      _drawLivePieces(canvas, u, state);
    } else {
      _drawStaticDefaultBasePieces(canvas, u);
    }

    // Moldura externa
    canvas.drawRect(
      Rect.fromLTWH(0, 0, side, side),
      Paint()
        ..color = AppColors.surfaceBoardFrame
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, u * 0.16),
    );
  }

  void _drawLivePieces(Canvas canvas, double u, LiveMatchState state) {
    final LivePlayer active = state.activePlayer;

    // Indicadores discretos de casa destino para jogadas legais do jogador humano
    if (state.turnPhase == LiveTurnPhase.awaitingMove && !active.isBot) {
      for (final move in state.legalMoves) {
        final Offset destUnit = move.toZone == LivePieceZone.goal
            ? const Offset(12.0, 12.0)
            : BoardSpec.progressCenterInUnits(active.color, move.toProgress);
        final Offset destPx = Offset(destUnit.dx * u, destUnit.dy * u);
        canvas.drawCircle(
          destPx,
          u * (0.28 + 0.08 * pulseValue),
          Paint()..color = (move.wouldCapture ? AppColors.statusError : AppColors.brandAccent).withValues(alpha: 0.72),
        );
      }
    }

    // Desenha primeiro peças não destacadas, depois peças destacáveis por cima para máxima visibilidade
    final List<({LivePlayer player, LivePiece piece, bool highlighted})> renderQueue = [];
    for (final player in state.players) {
      for (final piece in player.pieces) {
        final bool isHighlighted = player.id == active.id &&
            state.turnPhase == LiveTurnPhase.awaitingMove &&
            highlightedPieceIndices.contains(piece.pieceIndex);
        renderQueue.add((player: player, piece: piece, highlighted: isHighlighted));
      }
    }
    renderQueue.sort((a, b) => (a.highlighted ? 1 : 0).compareTo(b.highlighted ? 1 : 0));

    for (final item in renderQueue) {
      final Offset unitPos = pieceCenterInUnits(state, item.player, item.piece);
      final Offset pos = Offset(unitPos.dx * u, unitPos.dy * u);
      final Color fill = BoardSpec.primaryColor(item.player.color);
      final double baseRadius = item.piece.zone == LivePieceZone.base
          ? u * 0.56
          : (item.piece.zone == LivePieceZone.goal ? u * 0.36 : u * 0.44);

      if (item.highlighted) {
        // Halo dourado pulsante para peças tocáveis
        canvas.drawCircle(
          pos,
          baseRadius + u * (0.24 + 0.16 * pulseValue),
          Paint()..color = AppColors.brandAccent.withValues(alpha: 0.45 + 0.25 * (1 - pulseValue)),
        );
        canvas.drawCircle(
          pos,
          baseRadius + u * 0.12,
          Paint()
            ..color = AppColors.brandAccent
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.12,
        );
      }

      // Sombra de profundidade
      canvas.drawCircle(
        pos + Offset(0, u * 0.07),
        baseRadius,
        Paint()..color = Colors.black.withValues(alpha: 0.28),
      );
      // Corpo da peça
      canvas.drawCircle(pos, baseRadius, Paint()..color = fill);
      canvas.drawCircle(
        pos,
        baseRadius,
        Paint()
          ..color = item.highlighted ? Colors.white : AppColors.surfaceBoardFrame
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.10,
      );
      _drawCenteredText(
        canvas,
        '${item.piece.pieceIndex + 1}',
        pos,
        fontSize: baseRadius * 0.95,
        color: Colors.white,
      );
    }
  }

  void _drawStaticDefaultBasePieces(Canvas canvas, double u) {
    for (final color in BoardPlayerColor.values) {
      for (int i = 0; i < 4; i++) {
        final unitPos = baseSlotCenterInUnits(color, i);
        final pos = Offset(unitPos.dx * u, unitPos.dy * u);
        canvas.drawCircle(pos, u * 0.56, Paint()..color = BoardSpec.primaryColor(color));
        canvas.drawCircle(
          pos,
          u * 0.56,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.10,
        );
        _drawCenteredText(canvas, '${i + 1}', pos, fontSize: u * 0.44, color: Colors.white);
      }
    }
  }

  void _drawBase(
    Canvas canvas,
    double u,
    int gx,
    int gy,
    BoardPlayerColor colorKey,
    Paint borderPaint,
  ) {
    final Rect baseRect = Rect.fromLTWH(gx * u, gy * u, 9 * u, 9 * u);
    final Color primary = BoardSpec.primaryColor(colorKey);
    final Color soft = BoardSpec.softColor(colorKey);
    final Color dark = BoardSpec.darkColor(colorKey);

    canvas.drawRect(baseRect, Paint()..color = primary);
    canvas.drawRect(baseRect, borderPaint);

    final RRect innerCard = RRect.fromRectAndRadius(
      baseRect.deflate(u * 0.85),
      Radius.circular(u * 0.6),
    );
    canvas.drawRRect(innerCard, Paint()..color = Colors.white.withValues(alpha: 0.95));
    canvas.drawRRect(
      innerCard,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 0.1,
    );

    _drawCenteredText(
      canvas,
      BoardSpec.labelPt(colorKey),
      Offset(baseRect.center.dx, baseRect.top + u * 1.72),
      fontSize: u * 0.54,
      color: dark,
    );

    // 4 slots vazios da base (as peças vivas são desenhadas por cima em _drawLivePieces)
    for (int i = 0; i < 4; i++) {
      final Offset unitPos = baseSlotCenterInUnits(colorKey, i);
      final Offset pos = Offset(unitPos.dx * u, unitPos.dy * u);
      canvas.drawCircle(pos, u * 0.82, Paint()..color = soft);
      canvas.drawCircle(
        pos,
        u * 0.82,
        Paint()
          ..color = primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.09,
      );
    }
  }

  void _drawGoalTriangle(
    Canvas canvas,
    Offset a,
    Offset b,
    Offset c,
    Color fill,
    Paint borderPaint,
  ) {
    final Path path = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = fill.withValues(alpha: 0.9));
    canvas.drawPath(path, borderPaint);
  }

  void _drawCenteredText(
    Canvas canvas,
    String text,
    Offset center, {
    required double fontSize,
    required Color color,
    double angle = 0.0,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (angle != 0.0) {
      canvas.rotate(angle);
    }
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant OfficialBoardPainter oldDelegate) {
    return oldDelegate.matchState != matchState ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.highlightedPieceIndices.length != highlightedPieceIndices.length;
  }
}
