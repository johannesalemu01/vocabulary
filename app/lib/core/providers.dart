import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/audio/data/audio_service.dart';
import '../features/reminders/data/reminder_service.dart';
import 'network/api_client.dart';
import 'storage/local_store.dart';

/// Opened in `main()` before the app starts and injected with an override.
final localStoreProvider = Provider<LocalStore>(
  (ref) => throw UnimplementedError('localStoreProvider must be overridden in main()'),
);

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = AudioService();
  ref.onDispose(service.dispose);
  return service;
});

final reminderServiceProvider = Provider<ReminderService>((ref) => ReminderService());
