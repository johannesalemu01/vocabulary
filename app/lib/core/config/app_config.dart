/// Build-time configuration. Nothing secret lives here: the app only talks to our own backend,
/// which holds every provider API key.
///
/// Override at build time, e.g.
/// `flutter run --dart-define=API_BASE_URL=https://worddaily.example.com`.
abstract final class AppConfig {
  /// Defaults to localhost, which reaches the dev machine from a USB-connected Android phone
  /// after `adb reverse tcp:3000 tcp:3000`.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  static const appVersion = '1.0.0';
  static const wordnikUrl = 'https://www.wordnik.com';
  static const merriamWebsterUrl = 'https://www.merriam-webster.com';
  static const freeDictionaryUrl = 'https://dictionaryapi.dev';
  static const wiktionaryLicenseUrl = 'https://creativecommons.org/licenses/by-sa/3.0/';
}
