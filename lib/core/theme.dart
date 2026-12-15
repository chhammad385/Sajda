import 'package:flutter/material.dart';

/// ---------------------------------------------------------------------------
/// Sajda design system
///
/// A restrained, editorial Islamic-wellness palette: forest greens, warm ivory
/// surfaces, soft charcoal text, and sparing muted gold accents. Status is
/// never communicated by colour alone — every status also carries an icon and
/// a label elsewhere in the UI.
/// ---------------------------------------------------------------------------
class AppColors {
  AppColors._();

  // Brand greens
  static const Color emerald = Color(0xFF174D3A); // primary forest green
  static const Color emeraldDark = Color(0xFF103629); // deep evergreen
  static const Color emeraldLight = Color(0xFF1E6A4F);
  static const Color sage = Color(0xFFA8B9A0); // muted sage

  // Gold accent (use sparingly)
  static const Color gold = Color(0xFFC7A76C);
  static const Color goldSoft = Color(0xFFDCC38F);

  // Surfaces & text
  static const Color ivory = Color(0xFFF7F5EF); // warm ivory background
  static const Color ivoryCard = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF1EFE7); // subtle alt surface
  static const Color ink = Color(0xFF242A26); // soft charcoal
  static const Color inkSoft = Color(0xFF777F78); // secondary text
  static const Color border = Color(0xFFE6E7DF); // subtle border

  // Semantic status
  static const Color prayed = Color(0xFF1E6A4F);
  static const Color notPrayed = Color(0xFFB4663B); // warm terracotta
  static const Color unrecorded = Color(0xFFB4B9AD); // neutral sage-grey

  // Dark theme
  static const Color darkBg = Color(0xFF0E1512);
  static const Color darkCard = Color(0xFF17201B);
  static const Color darkSurfaceAlt = Color(0xFF1E2A23);
  static const Color darkInk = Color(0xFFECEDE6);
  static const Color darkInkSoft = Color(0xFF9BA69C);
  static const Color darkBorder = Color(0xFF28322B);
}

class AppSpacing {
  AppSpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double smd = 12;
  static const double md = 16;
  static const double lmd = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 44;
}

class AppRadius {
  AppRadius._();
  static const double sm = 10;
  static const double chip = 14;
  static const double card = 22;
  static const double hero = 28;
  static const double pill = 999;
}

/// Reusable text styles. Uses the platform default (Roboto on Android) for
/// reliable offline rendering, with tabular figures for times and counts.
class AppText {
  AppText._();

  static const List<FontFeature> _tnum = [FontFeature.tabularFigures()];

  static const TextStyle display = TextStyle(
      fontSize: 40, fontWeight: FontWeight.w800, height: 1.02, letterSpacing: -1);
  static const TextStyle displayNum = TextStyle(
      fontSize: 44,
      fontWeight: FontWeight.w800,
      height: 1.0,
      letterSpacing: -1.5,
      fontFeatures: _tnum);
  static const TextStyle title = TextStyle(
      fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.4);
  static const TextStyle heading = TextStyle(
      fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.2);
  static const TextStyle body = TextStyle(fontSize: 15, height: 1.4);
  static const TextStyle bodyStrong =
      TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.35);
  static const TextStyle label =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
  static const TextStyle caption = TextStyle(fontSize: 12, height: 1.3);
  static const TextStyle num = TextStyle(fontFeatures: _tnum);

  /// Small uppercase eyebrow label used above sections.
  static const TextStyle eyebrow = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.1,
      height: 1.2);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.emerald,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.emerald,
      secondary: AppColors.gold,
      surface: AppColors.ivoryCard,
      onSurface: AppColors.ink,
      outline: AppColors.border,
    );
    return _base(
      scheme: scheme,
      bg: AppColors.ivory,
      card: AppColors.ivoryCard,
      onBg: AppColors.ink,
      onBgSoft: AppColors.inkSoft,
      border: AppColors.border,
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.emerald,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.emeraldLight,
      secondary: AppColors.goldSoft,
      surface: AppColors.darkCard,
      onSurface: AppColors.darkInk,
      outline: AppColors.darkBorder,
    );
    return _base(
      scheme: scheme,
      bg: AppColors.darkBg,
      card: AppColors.darkCard,
      onBg: AppColors.darkInk,
      onBgSoft: AppColors.darkInkSoft,
      border: AppColors.darkBorder,
    );
  }

  static ThemeData _base({
    required ColorScheme scheme,
    required Color bg,
    required Color card,
    required Color onBg,
    required Color onBgSoft,
    required Color border,
  }) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      splashFactory: InkSparkle.splashFactory,
    );

    TextStyle t(TextStyle s, {Color? c}) => s.copyWith(color: c ?? onBg);

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        displaySmall: t(AppText.display),
        headlineMedium: t(AppText.title),
        titleLarge: t(AppText.title),
        titleMedium: t(AppText.heading),
        bodyLarge: t(AppText.body),
        bodyMedium: t(AppText.body),
        bodySmall: t(AppText.caption, c: onBgSoft),
        labelLarge: t(AppText.label),
        labelMedium: t(AppText.label),
        labelSmall: t(AppText.eyebrow, c: onBgSoft),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: onBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.title.copyWith(color: onBg, fontSize: 22),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: border),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: Colors.white,
          textStyle: AppText.bodyStrong,
          padding:
              const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.chip)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
            foregroundColor: scheme.primary, textStyle: AppText.label),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: onBg,
          side: BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.chip)),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(AppText.label),
          side: WidgetStatePropertyAll(BorderSide(color: border)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.chip))),
          backgroundColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected)
                  ? scheme.primary.withValues(alpha: 0.12)
                  : Colors.transparent),
          foregroundColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected) ? scheme.primary : onBgSoft),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: scheme.primary.withValues(alpha: 0.06),
        selectedColor: scheme.primary.withValues(alpha: 0.16),
        side: BorderSide(color: border),
        labelStyle: AppText.label.copyWith(color: onBg),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.chip)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.brightness == Brightness.dark
            ? AppColors.darkSurfaceAlt
            : AppColors.surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        labelStyle: TextStyle(color: onBgSoft),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: 0.12),
        elevation: 0,
        height: 66,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => AppText.caption
            .copyWith(
                fontSize: 11.5,
                fontWeight: s.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: s.contains(WidgetState.selected) ? scheme.primary : onBgSoft)),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected) ? scheme.primary : onBgSoft)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(AppRadius.hero))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.emeraldDark,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      sliderTheme: base.sliderTheme.copyWith(
        activeTrackColor: scheme.primary,
        thumbColor: scheme.primary,
        inactiveTrackColor: scheme.primary.withValues(alpha: 0.15),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? scheme.primary : null),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? scheme.primary.withValues(alpha: 0.4)
                : null),
      ),
    );
  }
}

/// Convenience context extensions for colours and text.
extension ThemeX on BuildContext {
  ColorScheme get scheme => Theme.of(this).colorScheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get onSoft => isDark ? AppColors.darkInkSoft : AppColors.inkSoft;
  Color get hairline => isDark ? AppColors.darkBorder : AppColors.border;
  Color get altSurface =>
      isDark ? AppColors.darkSurfaceAlt : AppColors.surfaceAlt;
}
