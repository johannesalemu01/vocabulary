import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/providers.dart';
import 'core/storage/local_store.dart';
import 'features/settings/settings_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final store = await LocalStore.open();
  final container = ProviderContainer(
    overrides: [localStoreProvider.overrideWithValue(store)],
    // Show errors immediately with a retry button instead of retrying silently in the background.
    retry: (_, _) => null,
  );

  // Re-register the daily reminder (e.g. after a time zone change); never block startup on it.
  unawaited(
    container.read(settingsProvider.notifier).restoreReminder().catchError((Object error) {
      debugPrint('Could not restore reminder: $error');
    }),
  );

  runApp(UncontrolledProviderScope(container: container, child: const WordDailyApp()));
}

void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in [
      ('Inter', 'assets/fonts/OFL-Inter.txt'),
      ('Instrument Serif', 'assets/fonts/OFL-InstrumentSerif.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([family], await rootBundle.loadString(file));
    }
  });
}
