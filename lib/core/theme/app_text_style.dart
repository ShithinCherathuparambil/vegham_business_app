import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

class AppTextStyle {
  static TextStyle get h1 => TextStyle(
        fontSize: 28.sp,
        fontWeight: FontWeight.bold,
        color: AppColors.onSurfaceLight,
      );

  static TextStyle get h2 => TextStyle(
        fontSize: 24.sp,
        fontWeight: FontWeight.w600,
        color: AppColors.onSurfaceLight,
      );

  static TextStyle get bodyLarge => TextStyle(
        fontSize: 16.sp,
        fontWeight: FontWeight.normal,
        color: AppColors.onSurfaceLight,
      );

  static TextStyle get bodyMedium => TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.normal,
        color: AppColors.onSurfaceLight,
      );

  static TextStyle get bodySmall => TextStyle(
        fontSize: 12.sp,
        fontWeight: FontWeight.normal,
        color: AppColors.mutedLight,
      );

  static TextStyle get h1Dark => h1.copyWith(color: AppColors.onSurfaceDark);
  static TextStyle get h2Dark => h2.copyWith(color: AppColors.onSurfaceDark);
  static TextStyle get bodyLargeDark =>
      bodyLarge.copyWith(color: AppColors.onSurfaceDark);
  static TextStyle get bodyMediumDark =>
      bodyMedium.copyWith(color: AppColors.onSurfaceDark);
  static TextStyle get bodySmallDark =>
      bodySmall.copyWith(color: AppColors.mutedDark);
}
