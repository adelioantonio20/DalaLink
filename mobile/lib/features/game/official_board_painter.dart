import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../core/config/board_spec.dart';
import '../../core/theme/app_colors.dart';

/// Renderizador de alta performance (60fps) do Tabuleiro Oficial do Não Te Errites
/// (Disposição Original da Imagem — Anti-horário, 80 casas, 4 corredores 1..9, 16 peças).
class OfficialBoardPainter extends CustomPainter {
  const OfficialBoardPainter({
    this.previewColor,
    this.previewProgress,
  });

  final BoardPlayerColor? previewColor;
  final int? previewProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = math.min(size.width, size.height);
    final double u = side / BoardSpec.gridUnits;

    final Paint borderPaint = Paint()
      ..color = AppColors.surfaceBoardFrame
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, u * 0.08);

    // Fundo branco geral
    canvas.drawRect(
      Rect.fromLTWH(0, 0, side, side),
      Paint()..color = Colors.white,
    );

    // 1. As 4 Bases (9x9 unidades cada)
    _drawBase(canvas, u, 0, 0, BoardPlayerColor.blue, borderPaint);
    _drawBase(canvas, u, 15, 0, BoardPlayerColor.red, borderPaint);
    _drawBase(canvas, u, 15, 15, BoardPlayerColor.green, borderPaint);
    _drawBase(canvas, u, 0, 15, BoardPlayerColor.purple, borderPaint);

    // 2. As 80 casas do percurso principal
    for (final cell in BoardSpec.perimeterCells) {
      final Rect rect = Rect.fromLTWH(
        cell.gx * u,
        cell.gy * u,
        cell.gw * u,
        cell.gh * u,
      );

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
        fontSize: cell.isFicha ? u * 0.56 : u * 0.46,
        color: textColor,
        angle: angle,
      );
    }

    // 3. Os 4 corredores finais individuais (1 a 9, substituindo I..IX)
    for (final arm in BoardArm.values) {
      final owner = BoardSpec.fichaOwnerByArm[arm]!;
      final fill = BoardSpec.softColor(owner);
      final dark = BoardSpec.darkColor(owner);
      final accent = BoardSpec.primaryColor(owner);

      for (final cell in BoardSpec.corridorCells(arm)) {
        final Rect rect = Rect.fromLTWH(
          cell.gx * u,
          cell.gy * u,
          cell.gw * u,
          cell.gh * u,
        );
        canvas.drawRect(rect, Paint()..color = fill);

        // Faixas laterais finas com a cor do jogador
        final Paint barPaint = Paint()..color = accent;
        if (rect.width > rect.height) {
          final double bw = u * 0.22;
          canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, bw, rect.height), barPaint);
          canvas.drawRect(Rect.fromLTWH(rect.right - bw, rect.top, bw, rect.height), barPaint);
        } else {
          final double bh = u * 0.22;
          canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, rect.width, bh), barPaint);
          canvas.drawRect(Rect.fromLTWH(rect.left, rect.bottom - bh, rect.width, bh), barPaint);
        }

        canvas.drawRect(rect, borderPaint);
        _drawCenteredText(
          canvas,
          '${cell.step}',
          rect.center,
          fontSize: u * 0.54,
          color: dark,
        );
      }
    }

    // 4. Área Central (META — 4x4 unidades)
    final Rect centerRect = Rect.fromLTWH(10 * u, 10 * u, 4 * u, 4 * u);
    final Offset mid = centerRect.center;
    canvas.drawRect(centerRect, Paint()..color = Colors.white);

    _drawGoalTriangle(
      canvas,
      centerRect.topLeft,
      centerRect.topRight,
      mid,
      BoardSpec.primaryColor(BoardSpec.fichaOwnerByArm[BoardArm.top]!),
      borderPaint,
    );
    _drawGoalTriangle(
      canvas,
      centerRect.topRight,
      centerRect.bottomRight,
      mid,
      BoardSpec.primaryColor(BoardSpec.fichaOwnerByArm[BoardArm.right]!),
      borderPaint,
    );
    _drawGoalTriangle(
      canvas,
      centerRect.bottomRight,
      centerRect.bottomLeft,
      mid,
      BoardSpec.primaryColor(BoardSpec.fichaOwnerByArm[BoardArm.bottom]!),
      borderPaint,
    );
    _drawGoalTriangle(
      canvas,
      centerRect.bottomLeft,
      centerRect.topLeft,
      mid,
      BoardSpec.primaryColor(BoardSpec.fichaOwnerByArm[BoardArm.left]!),
      borderPaint,
    );

    canvas.drawRect(centerRect, borderPaint);

    // Medalhão central META
    final double medalRadius = u * 1.02;
    canvas.drawCircle(mid, medalRadius, Paint()..color = AppColors.surfaceBoardFrame);
    canvas.drawCircle(
      mid,
      medalRadius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 0.14,
    );
    _drawCenteredText(
      canvas,
      'META',
      mid,
      fontSize: u * 0.44,
      color: Colors.white,
    );

    // Moldura externa
    canvas.drawRect(
      Rect.fromLTWH(0, 0, side, side),
      Paint()
        ..color = AppColors.surfaceBoardFrame
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, u * 0.16),
    );

    // 5. Peça de demonstração do percurso oficial (80 casas anti-horário + corredor 1..9 + META)
    if (previewColor != null && previewProgress != null) {
      final Offset unitCenter = BoardSpec.progressCenterInUnits(previewColor!, previewProgress!);
      final Offset pxCenter = Offset(unitCenter.dx * u, unitCenter.dy * u);
      canvas.drawCircle(
        pxCenter,
        u * 0.72,
        Paint()..color = AppColors.brandAccent.withValues(alpha: 0.42),
      );
      canvas.drawCircle(
        pxCenter,
        u * 0.48,
        Paint()..color = BoardSpec.primaryColor(previewColor!),
      );
      canvas.drawCircle(
        pxCenter,
        u * 0.48,
        Paint()
          ..color = AppColors.surfaceBoardFrame
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.12,
      );
      canvas.drawCircle(pxCenter, u * 0.16, Paint()..color = Colors.white);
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
      Offset(baseRect.center.dx, baseRect.top + u * 1.75),
      fontSize: u * 0.56,
      color: dark,
    );

    final List<Offset> pieceOffsets = [
      Offset(-1.65 * u, -0.55 * u),
      Offset(1.65 * u, -0.55 * u),
      Offset(-1.65 * u, 1.95 * u),
      Offset(1.65 * u, 1.95 * u),
    ];

    for (int i = 0; i < pieceOffsets.length; i++) {
      final Offset pos = baseRect.center + pieceOffsets[i];
      // Slot
      canvas.drawCircle(pos, u * 0.85, Paint()..color = soft);
      canvas.drawCircle(
        pos,
        u * 0.85,
        Paint()
          ..color = primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.1,
      );
      // Peça
      canvas.drawCircle(pos, u * 0.56, Paint()..color = primary);
      canvas.drawCircle(
        pos,
        u * 0.56,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.1,
      );
      _drawCenteredText(
        canvas,
        '${i + 1}',
        pos,
        fontSize: u * 0.44,
        color: Colors.white,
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
    return oldDelegate.previewColor != previewColor ||
        oldDelegate.previewProgress != previewProgress;
  }
}
