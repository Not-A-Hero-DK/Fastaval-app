import 'package:fastaval_app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Text styles used throughout the Fastaval app.
///
/// This class provides consistent text styling across the application.
/// All text styles are defined here to maintain visual consistency and
/// make it easy to update typography throughout the app.
///
/// Example usage:
/// ```dart
/// Text('Hello World', style: AppTextStyles.normal)
/// Text('Header', style: AppTextStyles.cardHeader)
/// ```
class AppTextStyles {
  // Private constructor to prevent instantiation
  AppTextStyles._();

  // Heading styles
  static const TextStyle cardHeader = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 20,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle menuCardHeader = TextStyle(
    color: AppColors.textPrimary,
    fontWeight: FontWeight.bold,
  );

  // Body text styles
  static const TextStyle normal = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
  );

  static const TextStyle normalBold = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle normalDisabled = TextStyle(
    color: AppColors.textDisabled,
    fontSize: 16,
  );

  static const TextStyle normalClickable = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
    decoration: TextDecoration.underline,
    decorationColor: Colors.black45,
  );

  // Small text styles
  static const TextStyle normalSubdued = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 10,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle normalSubduedExpired = TextStyle(
    color: AppColors.textDisabled,
    fontSize: 10,
    fontWeight: FontWeight.normal,
  );

  // Special styles
  static const TextStyle hint = TextStyle(
    color: AppColors.textHint,
  );

  static const TextStyle label = TextStyle(
    color: AppColors.textPrimary,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle appBarTitle = TextStyle(
    fontFamily: 'Roboto',
    color: AppColors.onPrimary,
    fontSize: 16,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle tabBar = TextStyle(
    color: AppColors.onPrimary,
    fontSize: 16,
  );
}
