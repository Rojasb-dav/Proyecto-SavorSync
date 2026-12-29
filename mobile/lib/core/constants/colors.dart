import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFFE85D26);
  static const Color secondary = Color(0xFF2D2D2D);
  static const Color background = Color(0xFFFAFAFA);
  static const Color accent = Color(0xFFF4A623);
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF757575);

  static const Color cardShadow = Color(0x14000000);
  static const Color divider = Color(0xFFE6E6E6);
  static const Color error = Color(0xFFD92D20);
  static const Color success = Color(0xFF12B76A);
}

/// Colores que cambian con el tema. En claro devuelven exactamente los de siempre.
extension ThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Fondo de tarjetas, hojas y barras.
  Color get card => Theme.of(this).cardColor;

  /// Texto principal.
  Color get ink => isDark ? Colors.white : AppColors.textPrimary;

  /// Texto secundario.
  Color get faint => isDark ? const Color(0xFFB3B3B3) : AppColors.textSecondary;

  /// Iconos neutros.
  Color get glyph => isDark ? const Color(0xFFE0E0E0) : AppColors.secondary;

  /// Recuadros dentro de una tarjeta.
  Color get inset => isDark ? const Color(0xFF2C2C2C) : AppColors.background;

  /// Hueco de una imagen que falta o está por elegir.
  Color get blank => isDark ? const Color(0xFF2C2C2C) : Colors.grey.shade100;

  Color get line => isDark ? Colors.grey.shade800 : AppColors.divider;
}
