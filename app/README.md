# WordDaily app

The Flutter app (Android and iOS). It only talks to the WordDaily backend in `../api`. It never
calls Wordnik, Merriam-Webster or the Free Dictionary itself, and it holds no API keys.

## Install the latest build

Every push to `main` that changes `app/` builds a release APK on GitHub Actions
(`.github/workflows/android-release.yml`) and publishes it as a GitHub release. It talks to the
hosted API at `https://vocabulary-uqg1.onrender.com`. On the phone, open:

https://github.com/johannesalemu01/vocabulary/releases/latest/download/worddaily.apk

and install it over the existing app. To build without pushing, use **Actions → Android release →
Run workflow**.

### Signing key

Android only installs an update signed with the same key as the installed app. The release key
lives outside the repository:

- `~/.android/worddaily-release.jks`: the keystore.
- `android/key.properties`: its path, alias and password. Git ignores this file.
- GitHub secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD` and `ANDROID_KEY_ALIAS`:
  the same key for CI. GitHub can't give them back, so keep a backup of the keystore and password.

If the key is lost, the next build can only be installed after uninstalling the app, which deletes
its saved words, streak and history. Without `key.properties`, local release builds use the debug
key instead.

## Run on an Android phone (USB)

1. On the phone, turn on **Developer options → USB debugging**, plug it in and accept the prompt.
   `adb devices` should list it.
2. Start the API in another terminal: `cd ../api && npm run dev` (port 3000).
3. Forward the phone's port 3000 to your computer, so `http://localhost:3000` on the phone reaches
   the API:
   ```bash
   adb reverse tcp:3000 tcp:3000
   ```
   Repeat this each time you reconnect the phone.
4. Run the app:
   ```bash
   flutter run
   ```

The API's `PUBLIC_BASE_URL` (`http://localhost:3000` by default) is used for audio links, so audio
works through the same forwarded port.

### Pointing at another server

The API address is set at build time, never in code:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:3000   # API on your Wi-Fi network
flutter build apk --dart-define=API_BASE_URL=https://api.example.com
```

Debug builds allow plain `http://`; release builds require `https://`.

## Structure

```
lib/
  main.dart, app.dart          startup, theme mode, router
  core/
    config/                    build-time settings (API_BASE_URL)
    network/                   API client, error mapping, Cached<T>
    storage/                   Hive boxes (JSON strings, no generated adapters)
    router/                    go_router: 5 tabs + full-screen quiz, word detail and dictionary results
    theme/                     colors, type scale, ThemeData (light and dark)
    widgets/                   buttons, chips, states, skeletons, motion
  features/
    words/                     Today, word detail, WordView, repository (network first, cache fallback)
    dictionary/                look up any word, recent searches, results kept for offline use
    quiz/                      quiz session, results, repository, best scores
    archive/                   paged, searchable archive and weekly review entry point
    favorites/                 saved words (stored whole, so they work offline)
    streak/                    local streak from active days
    reminders/                 daily notification at the chosen time
    audio/                     recordings cached on device, text-to-speech fallback
    offline/                   cache size and clearing
    settings/                  reminder, theme, offline, about and attribution
```

## Tests

```bash
flutter test
```

## Fonts

Instrument Serif and Inter are bundled under `assets/fonts` (SIL Open Font License; the license
texts ship with the app and appear under Settings → About → Open-source licenses).
