import 'package:material_ui/material_ui.dart';

/// Palette ufficiale di Sportiva: nero, antracite e verde lime.
abstract final class AppColors {
  static const black = Color(0xFF0B0D0E);
  static const background = Color(0xFF0F1213);
  static const surface = Color(0xFF181C1E);
  static const surfaceHigh = Color(0xFF22282A);
  static const surfaceHighest = Color(0xFF2C3335);
  static const outline = Color(0xFF353D40);

  static const lime = Color(0xFFC6F432);
  static const limeDark = Color(0xFF9BC21C);
  static const onLime = Color(0xFF0B0D0E);

  static const textPrimary = Color(0xFFF4F6F5);
  static const textSecondary = Color(0xFFA5AEB0);
  static const textMuted = Color(0xFF6E777A);

  static const success = Color(0xFF4ADE80);
  static const warning = Color(0xFFFBBF24);
  static const danger = Color(0xFFF87171);
  static const info = Color(0xFF60A5FA);

  /// Colori per i livelli di difficoltà.
  static const beginner = Color(0xFF4ADE80);
  static const intermediate = Color(0xFFFBBF24);
  static const advanced = Color(0xFFF87171);

  static Color fromHex(String? hex, {Color fallback = lime}) {
    if (hex == null || hex.isEmpty) return fallback;
    final cleaned = hex.replaceAll('#', '');
    final value = int.tryParse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
    return value == null ? fallback : Color(value);
  }
}
