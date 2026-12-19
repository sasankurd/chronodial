# ChronoDial

A luxury mechanical rotary dial timer and focus instrument. Offline-first, dark mode only, no accounts, no ads.

## Run it

This folder holds `lib/`, `test/` and `pubspec.yaml` only. Generate the platform folders once:

```bash
flutter create . --project-name chronodial --platforms=android,ios
flutter pub get
flutter run
```

`flutter create .` keeps the existing `lib/`, `test/` and `pubspec.yaml`. If it asks to overwrite `test/widget_test.dart`, keep this version.

Requirements: Flutter 3.27 or newer (the code uses `Color.withValues`).

## View it on the web (Cloudflare)

**If you deployed it as a Worker** (a `workers.dev` address): `wrangler.jsonc` already points Cloudflare at `build/web`. In the Worker's **Settings → Build**, set the build command to `bash cloudflare_build.sh` and keep the deploy command `npx wrangler deploy`.

**If you deployed it as Pages** (a `pages.dev` address):

1. Cloudflare dashboard → **Workers & Pages** → **Create** → **Pages** → **Connect to Git** → pick this repository.
2. Build settings:
   - Framework preset: **None**
   - Build command: `bash cloudflare_build.sh`
   - Build output directory: `build/web`
3. **Save and Deploy.** The first build takes about 5 minutes (it downloads Flutter). Every push to `main` redeploys.

On the web, haptics and keep-awake do nothing in some browsers, and the app is best viewed on a phone or a narrow window.

GitHub Actions (`.github/workflows/build.yml`) also builds and tests every push, so compile errors show up there.

## File map

| File | Purpose |
|---|---|
| `lib/main.dart` | Entry point, dark theme, portrait lock, system bars |
| `lib/theme/chrono_theme.dart` | Palette and tabular typography |
| `lib/models/timer_mode.dart` | The 6 modes: accent, tick density, ranges, detents |
| `lib/models/hardware_skin.dart` | Vault Safe, Luxury Watch, Camera Aperture |
| `lib/widgets/rotary_dial.dart` | Rotary dial: `CustomPainter` + gesture math (atan2, seam-safe delta, detent snapping) |
| `lib/widgets/dial_faces.dart` | Breath orb, analog desk clock, flip-digit readout |
| `lib/widgets/mode_selector_bar.dart` | Bottom bezel mode switcher |
| `lib/services/haptic_service.dart` | Distinct haptics per detent, mode switch, 3-2-1, phase, completion, breath |
| `lib/services/storage_service.dart` | `shared_preferences`: streak, focus totals, last mode/skin/intent, daily log |
| `lib/services/ambient_audio_service.dart` | Sleep Mixer audio (stubbed, compiles with no assets) |
| `lib/screens/home_screen.dart` | Main screen and the timer engine for all modes |
| `lib/screens/stats_screen.dart` | Stats sheet with 7-column heatmap |

## Smooth 120 Hz

- **iOS (ProMotion):** add this to `ios/Runner/Info.plist`:
  ```xml
  <key>CADisableMinimumFrameDurationOnPhone</key>
  <true/>
  ```
- **Android:** most 90/120 Hz phones use the high refresh rate automatically. If yours stays at 60 Hz, add the `flutter_displaymode` package and call `FlutterDisplayMode.setHighRefreshRate()` in `main()`.

## Sound

Sounds play through the `audioplayers` package (Android, iOS and web). The files in `assets/audio/` were synthesized for this app, so there are no licensing issues:

| File | Used for |
|---|---|
| `click.wav` | Dial detents, breath holds |
| `clunk.wav` | Mode switch, WORK/REST change |
| `tick.wav` | 3-2-1 countdown, inhale/exhale cues |
| `chime.wav` | Session complete |
| `brown_noise.wav`, `rain.wav`, `fan.wav`, `vinyl.wav` | Sleep Mixer (seamless 12 s loops) |

To use your own sounds, replace a file with one of the same name. Sounds and vibration can each be switched off in Settings.

On the web, browsers only allow audio after your first tap, so the very first click can be silent.

## Notes

- Timers use the wall clock, so they stay correct if the app is backgrounded briefly. There are no background notifications yet. That would need `flutter_local_notifications`.
- Any focus time of 1 minute or more is logged, even if you reset early.

## Languages

20 languages live in `lib/l10n/lang/` (one file each, all keyed like `en.dart`):
English, Kurdish (Sorani), Kurdish (Kurmanji), Arabic, Persian, Turkish, Chinese (Simplified), Hindi, Spanish, French, Bengali, Portuguese, Russian, Urdu, Indonesian, German, Japanese, Korean, Vietnamese, Italian.

Sorani, Arabic, Persian and Urdu switch the layout to right-to-left. Any missing key falls back to English. To fix a translation, edit the value in that language's file.

## Accounts and the App Store

Sign-in with Apple or Google is optional and backs up stats to Firebase (`lib/services/account_service.dart`). It stays switched off until `lib/firebase_options.dart` is filled in.

The iOS project lives in `ios/` (bundle ID `com.sasankurd.chronodial`). **APP_STORE.md** has the full publishing checklist. GitHub Actions builds the app on macOS:

- **iOS build check** compiles the iPhone app without signing.
- **iOS release** signs it and uploads it to App Store Connect (needs the secrets in APP_STORE.md).

**Google Play:** see **PLAY_STORE.md**. The Android project lives in `android/` (package `com.sasankurd.chronodial`). GitHub Actions has **Android build check**, plus **Android release**, which builds the signed `.aab` (needs the upload-key secrets).
