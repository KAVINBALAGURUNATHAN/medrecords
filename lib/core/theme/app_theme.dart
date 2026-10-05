import 'package:flutter/material.dart';

/// The app palette. Screens use Theme.of(context) (or these tokens) instead
/// of hard-coding colours.
abstract final class AppColors {
  static const background = Color(0xFFF8FAFC);
  static const card = Color(0xFFFFFFFF);
  static const primary = Color(0xFF1565C0);
  static const navy = Color(0xFF12304A);
  static const lightBlue = Color(0xFFE8F1FB);
  static const border = Color(0xFFD9E4EF);
  static const text = Color(0xFF263746);

  /// Spec #667788 is 4.40:1 on [background], below WCAG AA for body text.
  /// This is the closest shade that passes on both background and white.
  static const textSecondary = Color(0xFF5F7182);

  /// For icons and outlines.
  static const error = Color(0xFFD64545);

  /// For white text on a red fill: white on [error] is only 4.38:1.
  static const errorStrong = Color(0xFFC23B3B);
}

/// The single source of shapes and component styles.
abstract final class AppTheme {
  static const radius = 16.0;
  static const _controlRadius = 12.0;

  /// Comfortable touch target for primary actions (Material minimum is 48).
  static const buttonHeight = 56.0;

  static ThemeData light() {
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
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final textTheme = base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.navy,
    );
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_controlRadius),
    );
    final buttonText = textTheme.labelLarge
        ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme.copyWith(
        headlineSmall: textTheme.headlineSmall?.copyWith(color: AppColors.navy),
        titleLarge: textTheme.titleLarge?.copyWith(color: AppColors.navy),
        titleMedium: textTheme.titleMedium?.copyWith(color: AppColors.navy),
      ),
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
          fontWeight: FontWeight.w600,
          color: AppColors.navy,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: AppColors.navy.withValues(alpha: 0.12),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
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
        labelStyle: textTheme.labelLarge?.copyWith(color: AppColors.text),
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
