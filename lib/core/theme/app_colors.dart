import 'package:material_ui/material_ui.dart';

/// Vegham brand and semantic color tokens.
abstract final class AppColors {
  static const Color primary = Color(0xFFD4FF32);
  static const Color onPrimary = Color(0xFF101713);
  static const Color forest = Color(0xFF06291E);

  // Light
  static const Color backgroundLight = Color(0xFFF7F8EF);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color onSurfaceLight = Color(0xFF101713);
  static const Color mutedLight = Color(0xFF52645A);
  static const Color outlineLight = Color(0xFFD9E1D8);
  static const Color successLight = Color(0xFF16834A);
  static const Color warningLight = Color(0xFF9A5D0A);
  static const Color errorLight = Color(0xFFC73535);

  // Dark
  static const Color backgroundDark = Color(0xFF101713);
  static const Color surfaceDark = Color(0xFF19251E);
  static const Color onSurfaceDark = Color(0xFFF7F8EF);
  static const Color mutedDark = Color(0xFFB9C8B9);
  static const Color outlineDark = Color(0xFF43534A);
  static const Color successDark = Color(0xFF81E5A4);
  static const Color warningDark = Color(0xFFFFD080);
  static const Color errorDark = Color(0xFFFF9B9B);
}

/// ThemeExtension for semantic Vegham tokens.
@immutable
class VeghamColors extends ThemeExtension<VeghamColors> {
  const VeghamColors({
    required this.forest,
    required this.muted,
    required this.outline,
    required this.success,
    required this.warning,
    required this.error,
  });

  final Color forest;
  final Color muted;
  final Color outline;
  final Color success;
  final Color warning;
  final Color error;

  static const VeghamColors light = VeghamColors(
    forest: AppColors.forest,
    muted: AppColors.mutedLight,
    outline: AppColors.outlineLight,
    success: AppColors.successLight,
    warning: AppColors.warningLight,
    error: AppColors.errorLight,
  );

  static const VeghamColors dark = VeghamColors(
    forest: AppColors.forest,
    muted: AppColors.mutedDark,
    outline: AppColors.outlineDark,
    success: AppColors.successDark,
    warning: AppColors.warningDark,
    error: AppColors.errorDark,
  );

  @override
  VeghamColors copyWith({
    Color? forest,
    Color? muted,
    Color? outline,
    Color? success,
    Color? warning,
    Color? error,
  }) {
    return VeghamColors(
      forest: forest ?? this.forest,
      muted: muted ?? this.muted,
      outline: outline ?? this.outline,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
    );
  }

  @override
  VeghamColors lerp(ThemeExtension<VeghamColors>? other, double t) {
    if (other is! VeghamColors) return this;
    return VeghamColors(
      forest: Color.lerp(forest, other.forest, t) ?? forest,
      muted: Color.lerp(muted, other.muted, t) ?? muted,
      outline: Color.lerp(outline, other.outline, t) ?? outline,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      error: Color.lerp(error, other.error, t) ?? error,
    );
  }
}

extension VeghamThemeContextX on BuildContext {
  VeghamColors get veghamColors =>
      Theme.of(this).extension<VeghamColors>() ?? VeghamColors.light;
}
