import 'package:flutter/material.dart';

/// The WordDaily palette from `.superdesign/design-system.md`, resolved per brightness.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.hairline,
    required this.ink,
    required this.muted,
    required this.subtle,
    required this.actionBackground,
    required this.actionForeground,
    required this.accent,
    required this.accentTint,
    required this.success,
    required this.successTint,
    required this.error,
    required this.errorTint,
    required this.shadow,
  });

  static const light = AppColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF5F6F8),
    surfaceRaised: Color(0xFFFFFFFF),
    hairline: Color(0xFFE6E8EC),
    ink: Color(0xFF0F172A),
    muted: Color(0xFF3D4A5C),
    subtle: Color(0xFF5B6576),
    actionBackground: Color(0xFF000000),
    actionForeground: Color(0xFFFFFFFF),
    accent: Color(0xFF2E4BD9),
    accentTint: Color(0xFFEEF1FD),
    success: Color(0xFF157A4B),
    successTint: Color(0xFFE8F5EE),
    error: Color(0xFFB42318),
    errorTint: Color(0xFFFDEDEA),
    shadow: Color(0x2E0F172A),
  );

  static const dark = AppColors(
    background: Color(0xFF0B0F17),
    surface: Color(0xFF141A24),
    surfaceRaised: Color(0xFF141A24),
    hairline: Color(0xFF222A36),
    ink: Color(0xFFF1F3F7),
    muted: Color(0xFFA6B0C0),
    subtle: Color(0xFF8892A3),
    actionBackground: Color(0xFFFFFFFF),
    actionForeground: Color(0xFF0B0F17),
    accent: Color(0xFF8FA2FF),
    accentTint: Color(0xFF1A2140),
    success: Color(0xFF5FD39A),
    successTint: Color(0xFF10261B),
    error: Color(0xFFFF8A7A),
    errorTint: Color(0xFF2A1412),
    shadow: Color(0x66000000),
  );

  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color hairline;
  final Color ink;
  final Color muted;
  final Color subtle;
  final Color actionBackground;
  final Color actionForeground;
  final Color accent;
  final Color accentTint;
  final Color success;
  final Color successTint;
  final Color error;
  final Color errorTint;
  final Color shadow;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      hairline: mix(hairline, other.hairline),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      subtle: mix(subtle, other.subtle),
      actionBackground: mix(actionBackground, other.actionBackground),
      actionForeground: mix(actionForeground, other.actionForeground),
      accent: mix(accent, other.accent),
      accentTint: mix(accentTint, other.accentTint),
      success: mix(success, other.success),
      successTint: mix(successTint, other.successTint),
      error: mix(error, other.error),
      errorTint: mix(errorTint, other.errorTint),
      shadow: mix(shadow, other.shadow),
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
