import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Type scale: Instrument Serif for display text, Inter for everything else.
abstract final class AppFonts {
  static const display = 'InstrumentSerif';
  static const body = 'Inter';
}

/// Text styles from the design system. Colors default to ink; override with `copyWith`.
@immutable
class AppText {
  const AppText(this.colors);

  final AppColors colors;

  TextStyle get hero => TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 72,
        height: 0.95,
        letterSpacing: -2,
        color: colors.ink,
      );

  TextStyle get screenTitle => TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 40,
        height: 1,
        letterSpacing: -1,
        color: colors.ink,
      );

  TextStyle get displayLarge => TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 32,
        height: 1,
        letterSpacing: -1,
        color: colors.ink,
      );

  TextStyle get prompt => TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 30,
        height: 1.2,
        color: colors.ink,
      );

  TextStyle get quote => TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 26,
        height: 1.2,
        color: colors.ink,
      );

  TextStyle get listWord => TextStyle(
        fontFamily: AppFonts.display,
        fontSize: 24,
        height: 1.2,
        color: colors.ink,
      );

  TextStyle get partOfSpeech => TextStyle(
        fontFamily: AppFonts.display,
        fontStyle: FontStyle.italic,
        fontSize: 17,
        color: colors.muted,
      );

  TextStyle get body => TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 17,
        height: 1.5,
        color: colors.ink,
      );

  TextStyle get secondary => TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 15,
        height: 1.45,
        color: colors.muted,
      );

  TextStyle get caption => TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 13,
        height: 1.4,
        color: colors.subtle,
      );

  TextStyle get micro => TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 11 * 0.14,
        color: colors.subtle,
      );

  TextStyle get button => TextStyle(
        fontFamily: AppFonts.body,
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: colors.actionForeground,
      );
}

extension AppTextContext on BuildContext {
  AppText get text => AppText(colors);
}
