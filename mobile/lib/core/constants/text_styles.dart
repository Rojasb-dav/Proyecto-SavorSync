import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTextStyles {
  AppTextStyles._();

  // La Web de aceptación se ejecuta sin acceso a fuentes externas.
  static final bool _localWeb = const bool.fromEnvironment('LOCAL_DEMO') || kIsWeb &&
      const {'127.0.0.1', 'localhost', '::1'}.contains(Uri.base.host);

  static TextTheme theme(TextTheme base) =>
      _localWeb ? base.apply(fontFamily: 'Roboto') : GoogleFonts.interTextTheme(base);

  static TextStyle display(TextStyle style) =>
      _localWeb ? style.copyWith(fontFamily: 'Roboto') : GoogleFonts.playfairDisplay(textStyle: style);

  static TextStyle sans(TextStyle style) =>
      _localWeb ? style.copyWith(fontFamily: 'Roboto') : GoogleFonts.inter(textStyle: style);

  static TextStyle displayLarge = display(const TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  ));

  static TextStyle displayMedium = display(const TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
  ));

  static TextStyle headline = display(const TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
  ));

  static TextStyle title = sans(const TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
  ));

  static TextStyle bodyLarge = sans(const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
  ));

  static TextStyle body = sans(const TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
  ));

  static TextStyle caption = sans(const TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
  ));

  static TextStyle button = sans(const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  ));

  static TextStyle username = sans(const TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  ));

  static TextStyle subtle = sans(const TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
  ));
}
