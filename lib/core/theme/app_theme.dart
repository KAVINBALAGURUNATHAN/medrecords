import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// The app palette. Screens use Theme.of(context) (or these tokens) instead
/// of hard-coding colours.
/// The app font, bundled in assets/fonts (see pubspec.yaml).
const appFontFamily = 'AppRoboto';

/// AppRoboto has no Tamil letters; Tamil text is drawn with the bundled
/// Noto Sans Tamil (pubspec "NotoSansTamil") so it looks the same on
/// every phone instead of depending on the phone's own Tamil font.
const appFontFallback = ['NotoSansTamil'];

abstract final class AppColors {
  static const background = Color(0xFFF8FAFC);
  static const card = Color(0xFFFFFFFF);
  static const primary = Color(0xFF1565C0);
  static const navy = Color(0xFF12304A);
  static const lightBlue = Color(0xFFE8F1FB);
  static const border = Color(0xFFD9E4EF);
  static const text = Color(0xFF263746);

  /// Secondary text (labels, captions, dates). At least 5:1 on white,
  /// [background] and [lightBlue], so it stays readable for older eyes and
  /// on dim screens (the earlier #5F7182 was only 4.4:1 on [lightBlue]).
  static const textSecondary = Color(0xFF52657A);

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
  static const screen = lg;

  /// Clearance under lists so the floating "Add record" button never covers
  /// the last item.
  static const fabClearance = 104.0;
}

/// Page transition used for every route: the new page fades in while
/// rising a few pixels; the old page stays still. Short and calm, and
/// cheaper to draw than animating both pages (only one page is
/// composited with transparency per frame).
class FadeThroughPageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeThroughPageTransitionsBuilder();

  static const duration = Duration(milliseconds: 220);

  @override
  Duration get transitionDuration => duration;

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 180);

  static final _slide = Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero)
      .chain(CurveTween(curve: Curves.easeOutCubic));
  static final _fade = CurveTween(curve: Curves.easeOut);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return SlideTransition(
      position: animation.drive(_slide),
      child: FadeTransition(opacity: animation.drive(_fade), child: child),
    );
  }
}

/// The single source of shapes and component styles.
abstract final class AppTheme {
  static const radius = 16.0;
  static const _controlRadius = 12.0;

  /// Comfortable touch target for primary actions (Material minimum is 48).
  static const buttonHeight = 56.0;

  /// The app theme. Built once and reused: ThemeData (and its seeded colour
  /// scheme) is not cheap to create.
  static ThemeData light() => _light ??= _buildLight();
  static ThemeData? _light;

  static const pageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeThroughPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: FadeThroughPageTransitionsBuilder(),
      TargetPlatform.linux: FadeThroughPageTransitionsBuilder(),
      TargetPlatform.fuchsia: FadeThroughPageTransitionsBuilder(),
    },
  );

  /// Type scale for older readers: body text 16sp with a 1.4 line height,
  /// secondary text 14sp, nothing below 12sp, and titles clearly larger
  /// than body text. ThemeData's default text theme has no sizes until it
  /// is localized, so every size is set here explicitly.
  ///
  /// Letter spacing is 0 throughout: Material 3's 0.1-0.5 tracking makes
  /// body text look stretched and harder to read in words.
  static TextTheme appTextTheme(TextTheme t) => t.copyWith(
        headlineSmall: t.headlineSmall?.copyWith(fontSize: 26, height: 1.25, letterSpacing: 0, color: AppColors.navy),
        titleLarge: t.titleLarge?.copyWith(fontSize: 22, height: 1.25, letterSpacing: 0, color: AppColors.navy),
        titleMedium: t.titleMedium?.copyWith(fontSize: 18, height: 1.25, letterSpacing: 0, color: AppColors.navy),
        titleSmall: t.titleSmall?.copyWith(fontSize: 16, height: 1.25, letterSpacing: 0, fontWeight: FontWeight.w600),
        bodyLarge: t.bodyLarge?.copyWith(fontSize: 17, height: 1.4, letterSpacing: 0),
        bodyMedium: t.bodyMedium?.copyWith(fontSize: 16, height: 1.4, letterSpacing: 0),
        bodySmall: t.bodySmall?.copyWith(fontSize: 14, height: 1.4, letterSpacing: 0),
        labelLarge: t.labelLarge?.copyWith(fontSize: 16, height: 1.3, letterSpacing: 0),
        labelMedium: t.labelMedium?.copyWith(fontSize: 14, height: 1.3, letterSpacing: 0),
        labelSmall: t.labelSmall?.copyWith(fontSize: 12, height: 1.3, letterSpacing: 0),
      );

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
      outlineVariant: AppColors.border,
      error: AppColors.error,
      onError: Colors.white,
    );
    // Bundled static Roboto (pubspec "AppRoboto"): the system Roboto on
    // Android 15 is a variable font that Flutter draws condensed.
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
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_controlRadius),
    );
    final buttonText = textTheme.labelLarge
        ?.copyWith(fontSize: 16, letterSpacing: 0, fontWeight: FontWeight.w600);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      pageTransitionsTheme: pageTransitions,
      // A plain, subtle ripple instead of Material 3's sparkle shader.
      splashFactory: InkRipple.splashFactory,
      textTheme: appTextTheme(textTheme),
      iconTheme: const IconThemeData(color: AppColors.text),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.navy,
        surfaceTintColor: Colors.transparent,
        // A soft shadow once content scrolls under the bar, so text never
        // looks like it overlaps the title.
        scrolledUnderElevation: 3,
        shadowColor: AppColors.navy.withValues(alpha: 0.25),
        centerTitle: false,
        actionsIconTheme: const IconThemeData(color: AppColors.primary),
        // ThemeData's text theme has no sizes until Theme.of() localizes it,
        // so the size is set explicitly here.
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontSize: 22,
          height: 1.27,
          letterSpacing: 0,
          fontWeight: FontWeight.w600,
          color: AppColors.navy,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        // Flat with a hairline border: calm, and no shadow to draw for
        // every card while a list scrolls.
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
      // List rows: a clear title, a readable (never pale) subtitle.
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.primary,
        minVerticalPadding: AppSpacing.md,
        titleTextStyle: textTheme.bodyLarge?.copyWith(
          fontSize: 17,
          height: 1.35,
          letterSpacing: 0,
          fontWeight: FontWeight.w500,
          color: AppColors.text,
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
        indicatorColor: AppColors.primary,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: textTheme.titleSmall?.copyWith(fontSize: 16, letterSpacing: 0, fontWeight: FontWeight.w700),
        unselectedLabelStyle: textTheme.titleSmall?.copyWith(fontSize: 16, letterSpacing: 0, fontWeight: FontWeight.w500),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, buttonHeight),
          shape: controlShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          backgroundColor: AppColors.card,
          minimumSize: const Size(64, buttonHeight),
          shape: controlShape,
          side: const BorderSide(color: AppColors.border),
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(48, 48),
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: controlShape,
        extendedTextStyle: buttonText,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        helperStyle: const TextStyle(fontSize: 14, height: 1.35, color: AppColors.textSecondary),
        helperMaxLines: 3,
        errorMaxLines: 3,
        prefixIconColor: AppColors.primary,
        suffixIconColor: AppColors.textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.card,
        selectedColor: AppColors.lightBlue,
        checkmarkColor: AppColors.primary,
        side: const BorderSide(color: AppColors.border),
        labelStyle: textTheme.labelLarge?.copyWith(fontSize: 16, letterSpacing: 0, color: AppColors.text),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
        ),
      ),
      badgeTheme: const BadgeThemeData(backgroundColor: AppColors.primary),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.primary),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.border,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
      ),
    );
  }
}
