import 'package:flutter/material.dart';

/// 앱 전체 색. 화면에서는 색 값을 직접 쓰지 말고 여기 이름을 쓴다.
/// (디자인 시안 B · 터미널 다크)
abstract final class AppColors {
  // 바탕 → 카드 → 강조된 카드/행 순으로 밝아진다
  static const bg = Color(0xFF0E1116);
  static const surface = Color(0xFF161B22);
  static const surfaceHigh = Color(0xFF1C2330);
  static const border = Color(0xFF262C36);
  static const shadow = Color(0x73000000);

  static const text = Color(0xFFE6EDF3);
  static const muted = Color(0xFF8B949E); // 보조 글자 (라벨, 설명)
  static const faint = Color(0xFF7D8590); // 더 흐린 글자 (번호, 힌트) — 바탕 대비 4.5:1 이상

  static const accent = Color(0xFF3FB950);
  static const onAccent = bg; // 밝은 색 배경 위 글자

  // 아래는 용도별 이름이다. 같은 색을 가리키더라도 용도가 다르면 이름을 따로 둔다.

  static const success = accent;
  static const danger = Color(0xFFF85149);
  static const warning = Color(0xFFD29922);
  static const info = Color(0xFF58A6FF);

  /// 진도 단계: 마스터 / 학습 중 / 미학습
  static const mastered = Color(0xFFE3B341);
  static const inProgress = info;
  static const unstarted = faint;

  /// 단어 종류: 개념 용어 / 코딩 실무 / DB
  static const typeConcept = info;
  static const typePractical = accent;
  static const typeDb = Color(0xFFF0883E);

  /// 색 위에 깔리는 옅은 배경 (상태 박스, 칩 등)
  static Color tint(Color c, [double alpha = 0.12]) =>
      c.withValues(alpha: alpha);
}

/// 영단어·숫자·코드에 쓰는 고정폭 글꼴 (pubspec.yaml의 family 이름과 같아야 한다)
const kMonoFont = 'JetBrainsMono';

TextStyle mono({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
}) =>
    TextStyle(
      fontFamily: kMonoFont,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );

ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.accent,
    onPrimary: AppColors.onAccent,
    primaryContainer: AppColors.surfaceHigh,
    onPrimaryContainer: AppColors.text,
    secondary: AppColors.info,
    onSecondary: AppColors.onAccent,
    secondaryContainer: AppColors.surfaceHigh,
    onSecondaryContainer: AppColors.text,
    tertiary: AppColors.mastered,
    error: AppColors.danger,
    onError: AppColors.onAccent,
    surface: AppColors.bg,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerLowest: AppColors.bg,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: AppColors.surfaceHigh,
    surfaceContainerHighest: AppColors.surfaceHigh,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
  );

  const radius = BorderRadius.all(Radius.circular(12));
  const border = BorderSide(color: AppColors.border);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: const CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: radius, side: border),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        minimumSize: const Size(0, 48),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        side: border,
        minimumSize: const Size(0, 44),
        shape: const RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.accent),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: TextStyle(color: AppColors.faint),
      border: OutlineInputBorder(borderRadius: radius, borderSide: border),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: border),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.accent, width: 1.5),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: AppColors.surface,
      side: border,
      labelStyle: TextStyle(color: AppColors.text),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accent,
      linearTrackColor: AppColors.border,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: TextStyle(color: AppColors.text),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.surfaceHigh,
      surfaceTintColor: Colors.transparent,
    ),
  );
}
