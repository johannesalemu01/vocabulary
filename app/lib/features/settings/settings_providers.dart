import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import 'data/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(localStoreProvider)),
);

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(settingsRepositoryProvider).load();

  Future<void> setThemeMode(ThemeMode mode) => _update(state.copyWith(themeMode: mode));

  /// Turns the reminder on or off. Returns false when the user denied notification permission.
  Future<bool> setReminderEnabled(bool enabled) async {
    final reminders = ref.read(reminderServiceProvider);
    if (enabled) {
      if (!await reminders.requestPermission()) return false;
      await reminders.scheduleDaily(state.reminderTime);
    } else {
      await reminders.cancel();
    }
    await _update(state.copyWith(reminderEnabled: enabled));
    return true;
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    if (state.reminderEnabled) await ref.read(reminderServiceProvider).scheduleDaily(time);
    await _update(state.copyWith(reminderTime: time));
  }

  /// Re-registers the reminder on launch, e.g. after the time zone changed.
  Future<void> restoreReminder() async {
    if (state.reminderEnabled) await ref.read(reminderServiceProvider).scheduleDaily(state.reminderTime);
  }

  Future<void> _update(AppSettings next) async {
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
  }
}
