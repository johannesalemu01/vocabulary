import 'package:flutter/material.dart';

import '../../../core/storage/local_store.dart';

@immutable
class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.reminderEnabled,
    required this.reminderTime,
  });

  static const defaults = AppSettings(
    themeMode: ThemeMode.system,
    reminderEnabled: false,
    reminderTime: TimeOfDay(hour: 8, minute: 0),
  );

  final ThemeMode themeMode;
  final bool reminderEnabled;
  final TimeOfDay reminderTime;

  AppSettings copyWith({ThemeMode? themeMode, bool? reminderEnabled, TimeOfDay? reminderTime}) => AppSettings(
        themeMode: themeMode ?? this.themeMode,
        reminderEnabled: reminderEnabled ?? this.reminderEnabled,
        reminderTime: reminderTime ?? this.reminderTime,
      );
}

class SettingsRepository {
  SettingsRepository(this._store);

  final LocalStore _store;

  static const _theme = 'themeMode';
  static const _reminderEnabled = 'reminderEnabled';
  static const _reminderMinutes = 'reminderMinutes';

  AppSettings load() {
    final box = _store.settings;
    final themeName = box.get(_theme) as String?;
    final minutes = box.get(_reminderMinutes) as int?;
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (mode) => mode.name == themeName,
        orElse: () => AppSettings.defaults.themeMode,
      ),
      reminderEnabled: box.get(_reminderEnabled) as bool? ?? AppSettings.defaults.reminderEnabled,
      reminderTime: minutes == null
          ? AppSettings.defaults.reminderTime
          : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
  }

  Future<void> save(AppSettings settings) async {
    final box = _store.settings;
    await box.put(_theme, settings.themeMode.name);
    await box.put(_reminderEnabled, settings.reminderEnabled);
    await box.put(_reminderMinutes, settings.reminderTime.hour * 60 + settings.reminderTime.minute);
  }
}
