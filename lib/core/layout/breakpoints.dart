import 'package:material_ui/material_ui.dart';

/// Tipi di layout supportati. La scelta avviene in automatico in base alla
/// larghezza disponibile, tranne la TV che viene rilevata dal sistema.
enum LayoutKind { phone, tablet, desktop, tv }

abstract final class Breakpoints {
  static const tablet = 600.0;
  static const desktop = 1100.0;

  static LayoutKind of(BuildContext context, {bool isTv = false}) {
    if (isTv) return LayoutKind.tv;
    final width = MediaQuery.sizeOf(context).width;
    if (width >= desktop) return LayoutKind.desktop;
    if (width >= tablet) return LayoutKind.tablet;
    return LayoutKind.phone;
  }

  /// Padding orizzontale della pagina in base allo schermo.
  static double pagePadding(LayoutKind kind) => switch (kind) {
    LayoutKind.phone => 16,
    LayoutKind.tablet => 24,
    LayoutKind.desktop => 32,
    LayoutKind.tv => 48,
  };

  /// Numero di colonne per le griglie di card.
  static int gridColumns(double width, {double minTileWidth = 220}) => (width / minTileWidth).floor().clamp(1, 6);
}
