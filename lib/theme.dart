import 'package:flutter/material.dart';

// Manrope — переменный шрифт: жирность задаём осью wght, иначе Flutter рисует базовое начертание.
const wght400 = [FontVariation('wght', 400)];
const wght500 = [FontVariation('wght', 500)];
const wght600 = [FontVariation('wght', 600)];
const wght700 = [FontVariation('wght', 700)];
const wght800 = [FontVariation('wght', 800)];

List<FontVariation> wght(FontWeight? w) => [FontVariation('wght', (w ?? FontWeight.w400).value.toDouble())];

/// Палитра снята с макета: светлый серо-голубой фон, «стеклянные» карточки,
/// приглушённый тёмно-бирюзовый акцент и тёмный сегмент.
class AppColors {
  static const primary = Color(0xFF39687A);
  static const primaryDark = Color(0xFF2C5465);
  static const segment = Color(0xFF26323D);
  static const navSelected = Color(0xFFCFE5F6);

  static const bgTop = Color(0xFFEFF3FA);
  static const bgMid = Color(0xFFE5EBF6);
  static const bgBottom = Color(0xFFDDE5F2);

  static const glass = Color(0x99FFFFFF); // карточка
  static const glassStrong = Color(0xCCFFFFFF); // вложенная ячейка, поле
  static const glassBorder = Color(0xB3FFFFFF);
  static const shadow = Color(0x1F5A6F93);

  static const text = Color(0xFF0B1323);
  static const textSecondary = Color(0xFF3B4656);
  static const muted = Color(0xFF8A93A0);
  static const divider = Color(0x1A0B1323);

  static const success = Color(0xFF4E8A8C);
  static const warning = Color(0xFFE0952F);
  static const danger = Color(0xFFD0543F);
  static const tile = Color(0xB3FFFFFF);

  // Совместимость со старыми именами.
  static const background = bgMid;
  static const field = glassStrong;
  static const card = glass;
  static const chip = navSelected;
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Manrope',
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary, primary: AppColors.primary, surface: AppColors.bgMid),
    scaffoldBackgroundColor: AppColors.bgMid,
    splashFactory: InkRipple.splashFactory,
  );
  return base.copyWith(
    textTheme: _tight(base.textTheme).apply(bodyColor: AppColors.text, displayColor: AppColors.text, fontFamily: 'Manrope'),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.text,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
        disabledForegroundColor: Colors.white70,
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        elevation: 0,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontVariations: wght600, letterSpacing: -0.2),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.glass,
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: AppColors.glassBorder),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, fontVariations: wght600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, fontVariations: wght600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.glassStrong,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(color: AppColors.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.2),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.segment,
      behavior: SnackBarBehavior.floating,
      shape: StadiumBorder(),
    ),
  );
}

/// Material 3 по умолчанию разрежает буквы (letterSpacing 0.1–0.5) — в макете плотнее.
TextTheme _tight(TextTheme t) {
  TextStyle? f(TextStyle? s) => s?.copyWith(letterSpacing: 0, fontVariations: wght(s.fontWeight));
  return t.copyWith(
    displayLarge: f(t.displayLarge),
    displayMedium: f(t.displayMedium),
    displaySmall: f(t.displaySmall),
    headlineLarge: f(t.headlineLarge),
    headlineMedium: f(t.headlineMedium),
    headlineSmall: f(t.headlineSmall),
    titleLarge: f(t.titleLarge),
    titleMedium: f(t.titleMedium),
    titleSmall: f(t.titleSmall),
    bodyLarge: f(t.bodyLarge),
    bodyMedium: f(t.bodyMedium),
    bodySmall: f(t.bodySmall),
    labelLarge: f(t.labelLarge),
    labelMedium: f(t.labelMedium),
    labelSmall: f(t.labelSmall),
  );
}
