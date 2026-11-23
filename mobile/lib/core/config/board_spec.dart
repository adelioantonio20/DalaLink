import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

enum BoardPlayerColor { blue, red, green, purple }

enum BoardArm { top, right, bottom, left }

class TrackCellSpec {
  const TrackCellSpec({
    required this.cwIndex,
    required this.gx,
    required this.gy,
    this.gw = 1,
    this.gh = 1,
    this.isFicha = false,
    this.arm,
  });

  final int cwIndex;
  final int gx;
  final int gy;
  final int gw;
  final int gh;
  final bool isFicha;
  final BoardArm? arm;
}

class CorridorCellSpec {
  const CorridorCellSpec({
    required this.gx,
    required this.gy,
    required this.gw,
    required this.gh,
    required this.step,
  });

  final int gx;
  final int gy;
  final int gw;
  final int gh;
  final int step;
}

/// Especificação oficial aprovada do tabuleiro tradicional angolano Não Te Errites
/// (ADR-006 / docs/BOARD_SPEC.json):
/// - Grelha 24x24
/// - 80 casas no percurso principal (Disposição Original da Imagem — Anti-horário)
/// - 4 corredores finais individuais de 9 casas (1 a 9, sem números romanos)
/// - 4 bases (Azul, Vermelho, Verde, Roxo), 4 peças por jogador (16 no total)
class BoardSpec {
  const BoardSpec._();

  static const int gridUnits = 24;
  static const int perimeterLength = 80;
  static const int corridorLength = 9;
  static const int piecesPerPlayer = 4;
  static const int totalPieces = 16;
  static const bool financialModuleEnabled = false;

  static Color primaryColor(BoardPlayerColor c) {
    switch (c) {
      case BoardPlayerColor.blue:
        return AppColors.boardBlue;
      case BoardPlayerColor.red:
        return AppColors.boardRed;
      case BoardPlayerColor.green:
        return AppColors.boardGreen;
      case BoardPlayerColor.purple:
        return AppColors.boardPurple;
    }
  }

  static Color softColor(BoardPlayerColor c) {
    switch (c) {
      case BoardPlayerColor.blue:
        return AppColors.boardBlueSoft;
      case BoardPlayerColor.red:
        return AppColors.boardRedSoft;
      case BoardPlayerColor.green:
        return AppColors.boardGreenSoft;
      case BoardPlayerColor.purple:
        return AppColors.boardPurpleSoft;
    }
  }

  static Color darkColor(BoardPlayerColor c) {
    switch (c) {
      case BoardPlayerColor.blue:
        return AppColors.boardBlueDark;
      case BoardPlayerColor.red:
        return AppColors.boardRedDark;
      case BoardPlayerColor.green:
        return AppColors.boardGreenDark;
      case BoardPlayerColor.purple:
        return AppColors.boardPurpleDark;
    }
  }

  static String labelPt(BoardPlayerColor c) {
    switch (c) {
      case BoardPlayerColor.blue:
        return 'AZUL';
      case BoardPlayerColor.red:
        return 'VERMELHO';
      case BoardPlayerColor.green:
        return 'VERDE';
      case BoardPlayerColor.purple:
        return 'ROXO';
    }
  }

  /// Donos das 4 casas FICHA e corredores finais na Disposição Original (Anti-horário)
  static const Map<BoardArm, BoardPlayerColor> fichaOwnerByArm = {
    BoardArm.top: BoardPlayerColor.blue,
    BoardArm.right: BoardPlayerColor.red,
    BoardArm.bottom: BoardPlayerColor.green,
    BoardArm.left: BoardPlayerColor.purple,
  };

  /// Donos das 8 casas F (2 junto a cada base)
  static const Map<int, BoardPlayerColor> fCellOwners = {
    0: BoardPlayerColor.blue,
    10: BoardPlayerColor.blue,
    20: BoardPlayerColor.red,
    30: BoardPlayerColor.red,
    40: BoardPlayerColor.green,
    50: BoardPlayerColor.green,
    60: BoardPlayerColor.purple,
    70: BoardPlayerColor.purple,
  };

  /// Rótulo exacto da casa segundo a Disposição Original da Imagem (Anti-horário).
  static String trackLabel(TrackCellSpec cell) {
    if (cell.isFicha) return 'FICHA';
    if (fCellOwners.containsKey(cell.cwIndex)) return 'F';
    final int localNum = (10 - cell.cwIndex + 80) % 20;
    return '$localNum';
  }

  static const List<TrackCellSpec> perimeterCells = [
    // Segmento 0 (0..19)
    TrackCellSpec(cwIndex: 0, gx: 4, gy: 9),
    TrackCellSpec(cwIndex: 1, gx: 5, gy: 9),
    TrackCellSpec(cwIndex: 2, gx: 6, gy: 9),
    TrackCellSpec(cwIndex: 3, gx: 7, gy: 9),
    TrackCellSpec(cwIndex: 4, gx: 8, gy: 9),
    TrackCellSpec(cwIndex: 5, gx: 9, gy: 9),
    TrackCellSpec(cwIndex: 6, gx: 9, gy: 8),
    TrackCellSpec(cwIndex: 7, gx: 9, gy: 7),
    TrackCellSpec(cwIndex: 8, gx: 9, gy: 6),
    TrackCellSpec(cwIndex: 9, gx: 9, gy: 5),
    TrackCellSpec(cwIndex: 10, gx: 9, gy: 4),
    TrackCellSpec(cwIndex: 11, gx: 9, gy: 3),
    TrackCellSpec(cwIndex: 12, gx: 9, gy: 2),
    TrackCellSpec(cwIndex: 13, gx: 9, gy: 1),
    TrackCellSpec(cwIndex: 14, gx: 9, gy: 0),
    TrackCellSpec(cwIndex: 15, gx: 10, gy: 0, gw: 4, gh: 1, isFicha: true, arm: BoardArm.top),
    TrackCellSpec(cwIndex: 16, gx: 14, gy: 0),
    TrackCellSpec(cwIndex: 17, gx: 14, gy: 1),
    TrackCellSpec(cwIndex: 18, gx: 14, gy: 2),
    TrackCellSpec(cwIndex: 19, gx: 14, gy: 3),
    // Segmento 1 (20..39)
    TrackCellSpec(cwIndex: 20, gx: 14, gy: 4),
    TrackCellSpec(cwIndex: 21, gx: 14, gy: 5),
    TrackCellSpec(cwIndex: 22, gx: 14, gy: 6),
    TrackCellSpec(cwIndex: 23, gx: 14, gy: 7),
    TrackCellSpec(cwIndex: 24, gx: 14, gy: 8),
    TrackCellSpec(cwIndex: 25, gx: 14, gy: 9),
    TrackCellSpec(cwIndex: 26, gx: 15, gy: 9),
    TrackCellSpec(cwIndex: 27, gx: 16, gy: 9),
    TrackCellSpec(cwIndex: 28, gx: 17, gy: 9),
    TrackCellSpec(cwIndex: 29, gx: 18, gy: 9),
    TrackCellSpec(cwIndex: 30, gx: 19, gy: 9),
    TrackCellSpec(cwIndex: 31, gx: 20, gy: 9),
    TrackCellSpec(cwIndex: 32, gx: 21, gy: 9),
    TrackCellSpec(cwIndex: 33, gx: 22, gy: 9),
    TrackCellSpec(cwIndex: 34, gx: 23, gy: 9),
    TrackCellSpec(cwIndex: 35, gx: 23, gy: 10, gw: 1, gh: 4, isFicha: true, arm: BoardArm.right),
    TrackCellSpec(cwIndex: 36, gx: 23, gy: 14),
    TrackCellSpec(cwIndex: 37, gx: 22, gy: 14),
    TrackCellSpec(cwIndex: 38, gx: 21, gy: 14),
    TrackCellSpec(cwIndex: 39, gx: 20, gy: 14),
    // Segmento 2 (40..59)
    TrackCellSpec(cwIndex: 40, gx: 19, gy: 14),
    TrackCellSpec(cwIndex: 41, gx: 18, gy: 14),
    TrackCellSpec(cwIndex: 42, gx: 17, gy: 14),
    TrackCellSpec(cwIndex: 43, gx: 16, gy: 14),
    TrackCellSpec(cwIndex: 44, gx: 15, gy: 14),
    TrackCellSpec(cwIndex: 45, gx: 14, gy: 14),
    TrackCellSpec(cwIndex: 46, gx: 14, gy: 15),
    TrackCellSpec(cwIndex: 47, gx: 14, gy: 16),
    TrackCellSpec(cwIndex: 48, gx: 14, gy: 17),
    TrackCellSpec(cwIndex: 49, gx: 14, gy: 18),
    TrackCellSpec(cwIndex: 50, gx: 14, gy: 19),
    TrackCellSpec(cwIndex: 51, gx: 14, gy: 20),
    TrackCellSpec(cwIndex: 52, gx: 14, gy: 21),
    TrackCellSpec(cwIndex: 53, gx: 14, gy: 22),
    TrackCellSpec(cwIndex: 54, gx: 14, gy: 23),
    TrackCellSpec(cwIndex: 55, gx: 10, gy: 23, gw: 4, gh: 1, isFicha: true, arm: BoardArm.bottom),
    TrackCellSpec(cwIndex: 56, gx: 9, gy: 23),
    TrackCellSpec(cwIndex: 57, gx: 9, gy: 22),
    TrackCellSpec(cwIndex: 58, gx: 9, gy: 21),
    TrackCellSpec(cwIndex: 59, gx: 9, gy: 20),
    // Segmento 3 (60..79)
    TrackCellSpec(cwIndex: 60, gx: 9, gy: 19),
    TrackCellSpec(cwIndex: 61, gx: 9, gy: 18),
    TrackCellSpec(cwIndex: 62, gx: 9, gy: 17),
    TrackCellSpec(cwIndex: 63, gx: 9, gy: 16),
    TrackCellSpec(cwIndex: 64, gx: 9, gy: 15),
    TrackCellSpec(cwIndex: 65, gx: 9, gy: 14),
    TrackCellSpec(cwIndex: 66, gx: 8, gy: 14),
    TrackCellSpec(cwIndex: 67, gx: 7, gy: 14),
    TrackCellSpec(cwIndex: 68, gx: 6, gy: 14),
    TrackCellSpec(cwIndex: 69, gx: 5, gy: 14),
    TrackCellSpec(cwIndex: 70, gx: 4, gy: 14),
    TrackCellSpec(cwIndex: 71, gx: 3, gy: 14),
    TrackCellSpec(cwIndex: 72, gx: 2, gy: 14),
    TrackCellSpec(cwIndex: 73, gx: 1, gy: 14),
    TrackCellSpec(cwIndex: 74, gx: 0, gy: 14),
    TrackCellSpec(cwIndex: 75, gx: 0, gy: 10, gw: 1, gh: 4, isFicha: true, arm: BoardArm.left),
    TrackCellSpec(cwIndex: 76, gx: 0, gy: 9),
    TrackCellSpec(cwIndex: 77, gx: 1, gy: 9),
    TrackCellSpec(cwIndex: 78, gx: 2, gy: 9),
    TrackCellSpec(cwIndex: 79, gx: 3, gy: 9),
  ];

  static const Map<BoardPlayerColor, int> startTrackIndexByColor = {
    BoardPlayerColor.blue: 10,
    BoardPlayerColor.purple: 70,
    BoardPlayerColor.green: 50,
    BoardPlayerColor.red: 30,
  };

  static const Map<BoardPlayerColor, BoardArm> corridorArmByColor = {
    BoardPlayerColor.blue: BoardArm.top,
    BoardPlayerColor.purple: BoardArm.left,
    BoardPlayerColor.green: BoardArm.bottom,
    BoardPlayerColor.red: BoardArm.right,
  };

  static int? progressToTrackIndex(BoardPlayerColor color, int progress) {
    if (progress < 0 || progress > 75) return null;
    final int startIdx = startTrackIndexByColor[color]!;
    return ((startIdx - progress) % perimeterLength + perimeterLength) % perimeterLength;
  }

  /// Devolve o ponto central em unidades de grelha (0..24) para qualquer passo 0..85.
  static Offset progressCenterInUnits(BoardPlayerColor color, int progress) {
    if (progress >= 85) {
      return const Offset(12.0, 12.0);
    }
    if (progress >= 76) {
      final arm = corridorArmByColor[color]!;
      final cell = corridorCells(arm)[progress - 76];
      return Offset(cell.gx + cell.gw / 2.0, cell.gy + cell.gh / 2.0);
    }
    final int idx = progressToTrackIndex(color, progress.clamp(0, 75))!;
    final cell = perimeterCells[idx];
    return Offset(cell.gx + cell.gw / 2.0, cell.gy + cell.gh / 2.0);
  }

  static List<CorridorCellSpec> corridorCells(BoardArm arm) {
    return List.generate(corridorLength, (i) {
      switch (arm) {
        case BoardArm.top:
          return CorridorCellSpec(gx: 10, gy: 1 + i, gw: 4, gh: 1, step: i + 1);
        case BoardArm.right:
          return CorridorCellSpec(gx: 22 - i, gy: 10, gw: 1, gh: 4, step: i + 1);
        case BoardArm.bottom:
          return CorridorCellSpec(gx: 10, gy: 22 - i, gw: 4, gh: 1, step: i + 1);
        case BoardArm.left:
          return CorridorCellSpec(gx: 1 + i, gy: 10, gw: 1, gh: 4, step: i + 1);
      }
    });
  }
}
