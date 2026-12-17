import 'package:flutter/material.dart';

/// Corner radii. Use these instead of inline numbers.
class AppRadius {
  const AppRadius._();

  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 100;

  // Semantic aliases.
  static const double card = lg;
  static const double field = md;
  static const double thumbnail = md;
  static const double sheet = 28;
}

/// 4-pt spacing grid.
class AppSpacing {
  const AppSpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  /// Horizontal gutter for screen content.
  static const double gutter = 20;

  /// Minimum interactive size (Material / HIG).
  static const double minTouch = 48;
}

/// Motion tokens.
class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 120);
  static const Duration base = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 360);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;
  static const Curve bounce = Curves.elasticOut;

  /// Returns [duration], or zero when the platform asks for reduced motion.
  static Duration of(BuildContext context, Duration duration) {
    return MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : duration;
  }
}

/// Raw brand colors. Widgets should prefer `Theme.of(context).colorScheme`
/// or [AppPalette]; these exist for the theme builder itself.
class AppColors {
  const AppColors._();

  static const Color electricBlue = Color(0xFF0D76FE);
  static const Color electricBlueLight = Color(0xFF4C95FF);
  static const Color electricBlueDark = Color(0xFF075BC7);

  /// Highlight accent: favorites, celebration. Never for buttons.
  static const Color sunnyAmber = Color(0xFFFFB800);

  static const Color coralRed = Color(0xFFE5484D);
  static const Color coralRedLight = Color(0xFFFF6369);

  static const Color success = Color(0xFF16A34A);
  static const Color successLight = Color(0xFF4ADE80);

  // Slate neutrals.
  static const Color slate50 = Color(0xFFF7F8FA);
  static const Color slate100 = Color(0xFFF0F2F5);
  static const Color slate200 = Color(0xFFE3E7ED);
  static const Color slate300 = Color(0xFFCDD3DC);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate600 = Color(0xFF4B5563);
  static const Color slate900 = Color(0xFF0F172A);

  static const Color ink900 = Color(0xFF0B0F17);
  static const Color ink800 = Color(0xFF121722);
  static const Color ink700 = Color(0xFF191F2C);
  static const Color ink600 = Color(0xFF222938);
  static const Color ink500 = Color(0xFF2E3647);
  static const Color ink300 = Color(0xFF9AA3B5);

  /// Group colors: picked per group so groups are easy to tell apart.
  static const List<Color> groupHues = <Color>[
    Color(0xFF0D76FE), // blue
    Color(0xFF7C5CFF), // violet
    Color(0xFFE5484D), // red
    Color(0xFFF76B15), // orange
    Color(0xFF16A34A), // green
    Color(0xFF0EA5A4), // teal
    Color(0xFFD6409F), // pink
    Color(0xFFB08800), // ochre
  ];
}

/// Theme-dependent colors that Material's [ColorScheme] doesn't cover.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.favorite,
    required this.success,
    required this.skeletonBase,
    required this.skeletonHighlight,
    required this.cardBorder,
    required this.cardShadow,
    required this.textMuted,
    required this.snackBackground,
    required this.scrim,
  });

  final Color favorite;
  final Color success;
  final Color skeletonBase;
  final Color skeletonHighlight;
  final Color cardBorder;
  final List<BoxShadow> cardShadow;
  final Color textMuted;
  final Color snackBackground;
  final Color scrim;

  static const AppPalette light = AppPalette(
    favorite: AppColors.sunnyAmber,
    success: AppColors.success,
    skeletonBase: AppColors.slate100,
    skeletonHighlight: Color(0xFFFAFBFC),
    cardBorder: AppColors.slate200,
    cardShadow: <BoxShadow>[
      BoxShadow(color: Color(0x0A0F172A), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x080F172A), blurRadius: 12, offset: Offset(0, 4)),
    ],
    textMuted: AppColors.slate500,
    snackBackground: AppColors.slate900,
    scrim: Color(0x990B0F17),
  );

  static const AppPalette dark = AppPalette(
    favorite: Color(0xFFFFC53D),
    success: AppColors.successLight,
    skeletonBase: AppColors.ink700,
    skeletonHighlight: AppColors.ink600,
    cardBorder: AppColors.ink600,
    cardShadow: <BoxShadow>[],
    textMuted: AppColors.ink300,
    snackBackground: AppColors.ink500,
    scrim: Color(0xCC000000),
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? light;

  /// Color for a group, from its stored color index or a stable hash.
  static Color groupColor(String groupId, {int? colorIndex}) {
    final int index = colorIndex != null && colorIndex >= 0
        ? colorIndex
        : groupId.codeUnits.fold<int>(
            0,
            (int sum, int c) => (sum * 31 + c) & 0x7fffffff,
          );
    return AppColors.groupHues[index % AppColors.groupHues.length];
  }

  @override
  AppPalette copyWith({Color? favorite, Color? success}) => AppPalette(
    favorite: favorite ?? this.favorite,
    success: success ?? this.success,
    skeletonBase: skeletonBase,
    skeletonHighlight: skeletonHighlight,
    cardBorder: cardBorder,
    cardShadow: cardShadow,
    textMuted: textMuted,
    snackBackground: snackBackground,
    scrim: scrim,
  );

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) {
      return this;
    }
    return AppPalette(
      favorite: Color.lerp(favorite, other.favorite, t)!,
      success: Color.lerp(success, other.success, t)!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      skeletonHighlight: Color.lerp(
        skeletonHighlight,
        other.skeletonHighlight,
        t,
      )!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      snackBackground: Color.lerp(snackBackground, other.snackBackground, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  /// Monospace style for prompt text.
  static TextStyle promptTextStyle(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.textTheme.bodyMedium!.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: const <String>['Menlo', 'Roboto Mono', 'Courier New'],
      fontSize: 14,
      height: 1.6,
      letterSpacing: 0,
    );
  }

  static ThemeData _build(Brightness brightness) {
    final bool isLight = brightness == Brightness.light;
    final AppPalette palette = isLight ? AppPalette.light : AppPalette.dark;
    final ColorScheme base = ColorScheme.fromSeed(
      seedColor: AppColors.electricBlue,
      brightness: brightness,
    );
    final ColorScheme scheme = base.copyWith(
      primary: isLight ? AppColors.electricBlue : AppColors.electricBlueLight,
      onPrimary: Colors.white,
      primaryContainer: isLight
          ? const Color(0xFFE6F0FF)
          : const Color(0xFF15284A),
      onPrimaryContainer: isLight
          ? AppColors.electricBlueDark
          : const Color(0xFFB3D1FF),
      secondary: isLight ? AppColors.slate600 : AppColors.ink300,
      onSecondary: Colors.white,
      secondaryContainer: isLight ? AppColors.slate100 : AppColors.ink600,
      onSecondaryContainer: isLight ? AppColors.slate900 : Colors.white,
      tertiary: AppColors.sunnyAmber,
      onTertiary: const Color(0xFF2C1E00),
      error: isLight ? AppColors.coralRed : AppColors.coralRedLight,
      onError: Colors.white,
      errorContainer: isLight
          ? const Color(0xFFFDECEC)
          : const Color(0xFF3B1517),
      onErrorContainer: isLight
          ? const Color(0xFF9B1C20)
          : const Color(0xFFFFB4B6),
      surface: isLight ? AppColors.slate50 : AppColors.ink900,
      onSurface: isLight ? AppColors.slate900 : const Color(0xFFEDEFF3),
      onSurfaceVariant: isLight ? AppColors.slate600 : AppColors.ink300,
      surfaceContainerLowest: isLight ? Colors.white : AppColors.ink800,
      surfaceContainerLow: isLight ? Colors.white : AppColors.ink800,
      surfaceContainer: isLight ? AppColors.slate100 : AppColors.ink700,
      surfaceContainerHigh: isLight ? AppColors.slate100 : AppColors.ink600,
      surfaceContainerHighest: isLight ? AppColors.slate200 : AppColors.ink500,
      outline: isLight ? AppColors.slate300 : AppColors.ink500,
      outlineVariant: isLight ? AppColors.slate200 : AppColors.ink600,
      inverseSurface: palette.snackBackground,
      onInverseSurface: Colors.white,
      inversePrimary: AppColors.electricBlueLight,
    );
    final TextTheme textTheme = _textTheme(scheme);
    final OutlinedBorder buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: <ThemeExtension<dynamic>>[palette],
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: palette.cardBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        hintStyle: textTheme.bodyMedium?.copyWith(color: palette.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        border: _fieldBorder(scheme.outlineVariant),
        enabledBorder: _fieldBorder(scheme.outlineVariant),
        focusedBorder: _fieldBorder(scheme.primary, width: 2),
        errorBorder: _fieldBorder(scheme.error),
        focusedErrorBorder: _fieldBorder(scheme.error, width: 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, AppSpacing.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          textStyle: textTheme.labelLarge,
          shape: buttonShape,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, AppSpacing.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          textStyle: textTheme.labelLarge,
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, AppSpacing.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          textStyle: textTheme.labelLarge,
          shape: buttonShape,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
          foregroundColor: scheme.onSurfaceVariant,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        highlightElevation: 4,
        extendedTextStyle: textTheme.labelLarge?.copyWith(fontSize: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((
          Set<WidgetState> states,
        ) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: textTheme.labelLarge,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.snackBackground,
        actionTextColor: AppColors.electricBlueLight,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        insetPadding: const EdgeInsets.all(AppSpacing.md),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: scheme.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        iconColor: scheme.onSurfaceVariant,
        minVerticalPadding: 12,
        titleTextStyle: textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w500,
        ),
        subtitleTextStyle: textTheme.bodySmall,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        space: 1,
        thickness: 1,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: palette.snackBackground,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        textStyle: textTheme.labelMedium?.copyWith(color: Colors.white),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHigh,
      ),
    );
  }

  static OutlineInputBorder _fieldBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  /// One type scale for the whole app. Don't set `fontSize` inline.
  static TextTheme _textTheme(ColorScheme scheme) {
    final TextTheme base = Typography.material2021(colorScheme: scheme).black
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
    return base.copyWith(
      displaySmall: base.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.2,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.3,
      ),
      titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: base.bodyLarge?.copyWith(height: 1.5, letterSpacing: -0.1),
      bodyMedium: base.bodyMedium?.copyWith(height: 1.5, letterSpacing: -0.05),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 13,
        height: 1.45,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      labelMedium: base.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      labelSmall: base.labelSmall?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );
  }
}
