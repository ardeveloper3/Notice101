import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

class NoticeThemeExtension extends ThemeExtension<NoticeThemeExtension> {
  final Color? unreadCardColor;
  final Color? readCardColor;
  final Color? snackbarActionColor;

  const NoticeThemeExtension({
    required this.unreadCardColor,
    required this.readCardColor,
    required this.snackbarActionColor,
  });

  @override
  NoticeThemeExtension copyWith({
    Color? unreadCardColor,
    Color? readCardColor,
    Color? snackbarActionColor,
  }) {
    return NoticeThemeExtension(
      unreadCardColor: unreadCardColor ?? this.unreadCardColor,
      readCardColor: readCardColor ?? this.readCardColor,
      snackbarActionColor: snackbarActionColor ?? this.snackbarActionColor,
    );
  }

  @override
  NoticeThemeExtension lerp(
    ThemeExtension<NoticeThemeExtension>? other,
    double t,
  ) {
    if (other is! NoticeThemeExtension) return this;
    return NoticeThemeExtension(
      unreadCardColor: Color.lerp(unreadCardColor, other.unreadCardColor, t),
      readCardColor: Color.lerp(readCardColor, other.readCardColor, t),
      snackbarActionColor: Color.lerp(
        snackbarActionColor,
        other.snackbarActionColor,
        t,
      ),
    );
  }
}

abstract class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: AppColors.white,
        error: AppColors.error,
        surface: AppColors.surfaceLight,
      ),
      scaffoldBackgroundColor: AppColors.backgroundLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.backgroundLight,
        surfaceTintColor: AppColors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusL),
        ),
        color: AppColors.white,
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: MaterialStateBorderSide.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return const BorderSide(color: Colors.transparent);
          }
          return BorderSide(color: AppColors.ink.withOpacity(0.25));
        }),
        backgroundColor: AppColors.transparent,
        selectedColor: AppColors.primary,
        showCheckmark: false,
        labelStyle: MaterialStateTextStyle.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            );
          }
          return TextStyle(
            color: AppColors.ink.withOpacity(0.7),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          );
        }),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s),
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.primary,
        textColor: AppColors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusM),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        actionTextColor: AppColors.orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusM),
        ),
      ),
      extensions: const [
        NoticeThemeExtension(
          unreadCardColor: AppColors.softTint,
          readCardColor: AppColors.white,
          snackbarActionColor: AppColors.orange,
        ),
      ],
    );
  }

  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.dark,
        primary: AppColors.primary,
        onPrimary: AppColors.white,
        error: AppColors.error,
        surface: AppColors.surfaceDark,
      ),
      scaffoldBackgroundColor: AppColors.backgroundDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.backgroundDark,
        surfaceTintColor: AppColors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusL),
        ),
        color: AppColors.surfaceDark,
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: MaterialStateBorderSide.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return const BorderSide(color: Colors.transparent);
          }
          return BorderSide(color: AppColors.white.withOpacity(0.2));
        }),
        backgroundColor: AppColors.transparent,
        selectedColor: AppColors.primary,
        showCheckmark: false,
        labelStyle: MaterialStateTextStyle.resolveWith((states) {
          if (states.contains(MaterialState.selected)) {
            return const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            );
          }
          return TextStyle(
            color: AppColors.white.withOpacity(0.7),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          );
        }),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s),
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.primary,
        textColor: AppColors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusM),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceDark,
        actionTextColor: AppColors.orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusM),
        ),
      ),
      extensions: [
        NoticeThemeExtension(
          unreadCardColor: AppColors.primary.withOpacity(0.1),
          readCardColor: AppColors.surfaceDark,
          snackbarActionColor: AppColors.orange,
        ),
      ],
    );
  }
}
