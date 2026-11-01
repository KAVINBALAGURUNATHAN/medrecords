import 'package:flutter/material.dart';

import 'app_motion.dart';
import 'app_surfaces.dart';

export 'app_icons.dart';
export 'app_motion.dart';
export 'app_surfaces.dart';

/// The app font, bundled in assets/fonts (see pubspec.yaml): Plus Jakarta
/// Sans, static Regular / Medium / SemiBold / Bold. Open, friendly shapes
/// with a tall x-height and clear digits for older eyes.
const appFontFamily = 'PlusJakartaSans';

/// Plus Jakarta Sans has no Tamil letters; Tamil text is drawn with the
/// bundled Noto Sans Tamil (pubspec "NotoSansTamil") so it looks the same
/// on every phone instead of depending on the phone's own Tamil font.
const appFontFallback = ['NotoSansTamil'];

/// Tabular (equal-width) digits, so times and counts line up in lists.
const appNumberFeatures = [FontFeature.tabularFigures()];

/// The app palette: calm white and blue. Screens use Theme.of(context) (or
/// these tokens) instead of hard-coding colours. Colour is never the only
/// signal: every status also has words and an icon.
abstract final class AppColors {
  /// Screen background: a faint cool tint, so white cards stand out softly.
  static const background = Color(0xFFF5F7FB);
  static const card = Color(0xFFFFFFFF);

  /// The one primary blue (buttons, links, selected states).
  static const primary = Color(0xFF1565C0);

  /// Headings and values.
  static const navy = Color(0xFF12304A);

  /// Soft blue tint (selected chips, tonal buttons, icon wells).
  static const lightBlue = Color(0xFFEAF2FC);

  /// Outlines of inputs and outlined containers.
  static const border = Color(0xFFDDE5EE);

  /// Separators between rows: about 6% navy on white.
  static const hairline = Color(0xFFEBEFF3);

  /// Slate line of the timeline rail: visible on [background], quieter than
  /// text.
  static const rail = Color(0xFFC3CEDA);

  /// Body text.
  static const text = Color(0xFF263746);

  /// Secondary text (labels, captions, dates). At least 5:1 on white,
  /// [background] and [lightBlue], so it stays readable for older eyes and
  /// on dim screens.
  static const textSecondary = Color(0xFF52657A);

  /// Calm green for "Taken" / all good (text-safe on white and [successSoft]).
  static const success = Color(0xFF1E7A4C);
  static const successSoft = Color(0xFFE6F4EC);

  /// Coral for "Missed" and errors (text-safe on white and [coralSoft]).
  static const coral = Color(0xFFBF4136);
  static const coralSoft = Color(0xFFFCEDEA);

  /// Amber for "check this" (text-safe on white and [amberSoft]).
  static const amber = Color(0xFF855600);
  static const amberSoft = Color(0xFFFFF4DB);

  /// For icons and outlines.
  static const error = Color(0xFFD64545);

  /// For white text on a red fill: white on [error] is only 4.38:1.
  static const errorStrong = Color(0xFFC23B3B);
}

/// The 8-point spacing scale. Paddings and gaps use these tokens so every
/// screen has the same rhythm.
abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Side margin of screen content.
  static const screen = 20.0;

  /// Space between sections of a screen.
  static const section = 28.0;

  /// Clearance under lists so the floating "Add record" button never covers
  /// the last item.
  static const fabClearance = 104.0;
}

/// Page transition used for every route: the new page fades in while
/// rising 8px with a strong ease-out; the old page stays still. Short and
/// calm, and cheaper to draw than animating both pages. With reduced motion
/// the page only fades.
class FadeThroughPageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeThroughPageTransitionsBuilder();

  static const duration = AppMotion.pageIn;

  @override
  Duration get transitionDuration => duration;

  @override
  Duration get reverseTransitionDuration => AppMotion.pageOut;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return RisePageTransition(animation: animation, child: child);
  }
}

/// Fade + small rise, in pixels (the same on every screen size).
class RisePageTransition extends StatelessWidget {
  const RisePageTransition({super.key, required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: animation, curve: AppMotion.enter, reverseCurve: AppMotion.exit);
    final fade = FadeTransition(opacity: curved, child: child);
    if (AppMotion.reduced(context)) return fade;
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, AppMotion.rise * (1 - curved.value)),
        child: child,
      ),
      child: fade,
    );
  }
}

/// The single source of shapes and component styles.
abstract final class AppTheme {
  /// Card radius.
  static const radius = AppRadius.card;

  /// Comfortable touch target for primary actions (Material minimum is 48).
  static const buttonHeight = 56.0;

  /// The app theme. Built once and reused: ThemeData (and its seeded colour
  /// scheme) is not cheap to create.
  static ThemeData light() => _light ??= _buildLight();
  static ThemeData? _light;

  static const pageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeThroughPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeThroughPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeThroughPageTransitionsBuilder(),
      TargetPlatform.windows: FadeThroughPageTransitionsBuilder(),
      TargetPlatform.linux: FadeThroughPageTransitionsBuilder(),
      TargetPlatform.fuchsia: FadeThroughPageTransitionsBuilder(),
    },
  );

  /// Type scale for older readers: body text 16-17sp with a 1.45 line
  /// height, secondary text 14sp, nothing below 12sp, and titles clearly
  /// larger than body text. ThemeData's default text theme has no sizes
  /// until it is localized, so every size is set here explicitly.
  ///
  /// Letter spacing is 0 (Material 3's 0.1-0.5 tracking makes body text look
  /// stretched); only large headlines are tightened slightly. Digits are
  /// tabular everywhere so times line up.
  static TextTheme appTextTheme(TextTheme t) {
    TextStyle? s(TextStyle? base, double size, double height, FontWeight weight, {Color? color, double tracking = 0}) =>
        base?.copyWith(
          fontSize: size,
          height: height,
          letterSpacing: tracking,
          fontWeight: weight,
          color: color,
          fontFeatures: appNumberFeatures,
        );
    return t.copyWith(
      displaySmall: s(t.displaySmall, 34, 1.18, FontWeight.w700, color: AppColors.navy, tracking: -0.4),
      headlineMedium: s(t.headlineMedium, 30, 1.2, FontWeight.w700, color: AppColors.navy, tracking: -0.3),
      headlineSmall: s(t.headlineSmall, 26, 1.23, FontWeight.w700, color: AppColors.navy, tracking: -0.2),
      titleLarge: s(t.titleLarge, 22, 1.27, FontWeight.w700, color: AppColors.navy),
      titleMedium: s(t.titleMedium, 18, 1.3, FontWeight.w600, color: AppColors.navy),
      titleSmall: s(t.titleSmall, 16, 1.3, FontWeight.w600),
      bodyLarge: s(t.bodyLarge, 17, 1.45, FontWeight.w400),
      bodyMedium: s(t.bodyMedium, 16, 1.45, FontWeight.w400),
      bodySmall: s(t.bodySmall, 14, 1.45, FontWeight.w400),
      labelLarge: s(t.labelLarge, 16, 1.3, FontWeight.w600),
      labelMedium: s(t.labelMedium, 14, 1.3, FontWeight.w500),
      labelSmall: s(t.labelSmall, 12, 1.3, FontWeight.w500),
    );
  }

  /// A field's label on detail screens ("Doctor"): small and muted.
  static const fieldLabel = TextStyle(
    fontFamily: appFontFamily,
    fontFamilyFallback: appFontFallback,
    fontSize: 14,
    height: 1.3,
    letterSpacing: 0,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  /// A field's value on detail screens ("Dr. Arun Kumar"): clearly the
  /// dominant text of the row.
  static const fieldValue = TextStyle(
    fontFamily: appFontFamily,
    fontFamilyFallback: appFontFallback,
    fontSize: 18,
    height: 1.35,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
    color: AppColors.navy,
    fontFeatures: appNumberFeatures,
  );

  /// Section headings on screens ("Test results").
  static const sectionTitle = TextStyle(
    fontFamily: appFontFamily,
    fontFamilyFallback: appFontFallback,
    fontSize: 20,
    height: 1.25,
    letterSpacing: 0,
    fontWeight: FontWeight.w700,
    color: AppColors.navy,
  );

  /// Pill shape of buttons and chips.
  static const pill = StadiumBorder();

  static ThemeData _buildLight() {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.lightBlue,
      onPrimaryContainer: AppColors.navy,
      secondary: AppColors.primary,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.lightBlue,
      onSecondaryContainer: AppColors.navy,
      surface: AppColors.card,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textSecondary,
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: AppColors.card,
      surfaceContainerLow: AppColors.background,
      surfaceContainer: AppColors.background,
      surfaceContainerHigh: AppColors.lightBlue,
      surfaceContainerHighest: AppColors.lightBlue,
      outline: AppColors.border,
      outlineVariant: AppColors.hairline,
      error: AppColors.error,
      onError: Colors.white,
      shadow: AppColors.navy,
    );
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: appFontFamily,
      fontFamilyFallback: appFontFallback,
    );
    final textTheme = base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.navy,
    );
    final buttonText = textTheme.labelLarge?.copyWith(
      fontSize: 16,
      height: 1.25,
      letterSpacing: 0,
      fontWeight: FontWeight.w600,
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 12);
    // Calm press feedback: a soft tint instead of a big ripple.
    final pressOverlay = WidgetStateProperty.resolveWith<Color?>((states) {
      if (states.contains(WidgetState.pressed)) return AppColors.navy.withValues(alpha: 0.08);
      if (states.contains(WidgetState.focused) || states.contains(WidgetState.hovered)) {
        return AppColors.navy.withValues(alpha: 0.04);
      }
      return null;
    });

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      pageTransitionsTheme: pageTransitions,
      // A plain, subtle ripple instead of Material 3's sparkle shader.
      splashFactory: InkRipple.splashFactory,
      textTheme: appTextTheme(textTheme),
      iconTheme: const IconThemeData(color: AppColors.text, size: 24),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.navy,
        surfaceTintColor: Colors.transparent,
        // A hairline-soft shadow once content scrolls under the bar, so
        // text never looks like it overlaps the title.
        scrolledUnderElevation: 2,
        shadowColor: AppColors.navy.withValues(alpha: 0.18),
        centerTitle: false,
        titleSpacing: AppSpacing.screen,
        iconTheme: const IconThemeData(color: AppColors.navy),
        actionsIconTheme: const IconThemeData(color: AppColors.primary),
        // ThemeData's text theme has no sizes until Theme.of() localizes it,
        // so the size is set explicitly here.
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 21,
          height: 1.27,
          letterSpacing: 0,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        // No grey outline: white cards float on the tinted background with
        // a soft, very diffused navy shadow.
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: SoftShadowBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          shadows: AppShadows.card,
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.hairline, space: 1, thickness: 1),
      // List rows: a clear title, a readable (never pale) subtitle.
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.primary,
        minVerticalPadding: AppSpacing.md,
        horizontalTitleGap: AppSpacing.lg,
        titleTextStyle: textTheme.bodyLarge?.copyWith(
          fontSize: 17,
          height: 1.35,
          letterSpacing: 0,
          fontWeight: FontWeight.w600,
          color: AppColors.navy,
        ),
        subtitleTextStyle: textTheme.bodyMedium?.copyWith(
          fontSize: 15,
          height: 1.4,
          letterSpacing: 0,
          color: AppColors.textSecondary,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textSecondary,
        dividerColor: AppColors.hairline,
        indicatorSize: TabBarIndicatorSize.tab,
        // A short rounded bar under the selected tab (plus bold text).
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(width: 3, color: AppColors.primary),
          borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
          insets: EdgeInsets.symmetric(horizontal: 28),
        ),
        overlayColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.pressed) ? AppColors.navy.withValues(alpha: 0.06) : null,
        ),
        labelStyle: textTheme.titleSmall?.copyWith(fontSize: 16, letterSpacing: 0, fontWeight: FontWeight.w700),
        unselectedLabelStyle:
            textTheme.titleSmall?.copyWith(fontSize: 16, letterSpacing: 0, fontWeight: FontWeight.w500),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.hairline,
          disabledForegroundColor: AppColors.textSecondary,
          minimumSize: const Size(64, buttonHeight),
          padding: buttonPadding,
          shape: pill,
          elevation: 0,
          textStyle: buttonText,
        ).copyWith(overlayColor: pressOverlay),
      ),
      // Secondary actions: a tonal pill (soft blue, no outline).
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          backgroundColor: AppColors.lightBlue,
          disabledForegroundColor: AppColors.textSecondary,
          minimumSize: const Size(64, buttonHeight),
          padding: buttonPadding,
          shape: pill,
          side: BorderSide.none,
          textStyle: buttonText,
        ).copyWith(overlayColor: pressOverlay),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: pill,
          textStyle: buttonText,
        ).copyWith(overlayColor: pressOverlay),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)).copyWith(overlayColor: pressOverlay),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: AppColors.lightBlue,
          selectedForegroundColor: AppColors.navy,
          foregroundColor: AppColors.text,
          side: const BorderSide(color: AppColors.border),
          minimumSize: const Size(48, 48),
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        focusElevation: 3,
        hoverElevation: 4,
        highlightElevation: 2,
        shape: pill,
        extendedTextStyle: buttonText,
        extendedPadding: const EdgeInsets.symmetric(horizontal: 22),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        floatingLabelStyle: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        helperStyle: const TextStyle(fontSize: 14, height: 1.35, color: AppColors.textSecondary),
        helperMaxLines: 3,
        errorMaxLines: 3,
        prefixIconColor: AppColors.primary,
        suffixIconColor: AppColors.textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.card,
        selectedColor: AppColors.lightBlue,
        checkmarkColor: AppColors.primary,
        side: const BorderSide(color: AppColors.border),
        labelStyle: textTheme.labelLarge?.copyWith(fontSize: 16, letterSpacing: 0, color: AppColors.text),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: pill,
      ),
      badgeTheme: const BadgeThemeData(backgroundColor: AppColors.primary),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.lightBlue,
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.transparent : AppColors.border,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: AppColors.lightBlue,
        indicatorShape: pill,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 26,
            color: s.contains(WidgetState.selected) ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => textTheme.labelLarge?.copyWith(
            fontSize: 14,
            height: 1.25,
            letterSpacing: 0,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? AppColors.navy : AppColors.textSecondary,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.border,
        dragHandleSize: const Size(36, 4),
        modalBarrierColor: AppColors.navy.withValues(alpha: 0.32),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        barrierColor: AppColors.navy.withValues(alpha: 0.32),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: AppColors.navy.withValues(alpha: 0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.control)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.control)),
      ),
    );
  }
}
