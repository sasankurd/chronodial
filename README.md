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

## Adding real sound (mechanical clicks + ambient layers)

The app runs silently with no audio files. To turn sound on:

1. **Drop the files here** (create the folder):
   ```
   assets/audio/click.wav        <- short dial detent tick (under 30 ms works best)
   assets/audio/clunk.wav        <- heavier mode-switch detent
   assets/audio/chime.wav        <- session complete
   assets/audio/brown_noise.wav  <- seamless loops for the Sleep Mixer
   assets/audio/rain.wav
   assets/audio/fan.wav
   assets/audio/vinyl.wav
   ```
   Use `.wav` for clicks (no decode delay). Loops can be `.wav` or `.mp3`, but make sure they loop without a gap.

2. **Enable the package and assets** in `pubspec.yaml`:
   ```yaml
   dependencies:
     flutter_soloud: ^3.1.0

   flutter:
     assets:
       - assets/audio/
   ```
   Then run `flutter pub get`.

3. **Ambient layers:** in `lib/services/ambient_audio_service.dart`, uncomment the import and every `TODO(audio)` block. The service already loads each layer, plays it looping, and applies `layerVolume × master` so the fade-out timer works.

4. **Mechanical clicks:** in `lib/services/haptic_service.dart`, load the click once at startup and play it inside `detent()`:
   ```dart
   // At startup (e.g. in main() after SoLoud.instance.init()):
   final click = await SoLoud.instance.loadAsset('assets/audio/click.wav');

   // In HapticService.detent():
   SoLoud.instance.play(click, volume: 0.35);
   ```
   SoLoud is built for low-latency playback, so clicks stay in sync with fast dial spins.

5. **Init order:** call `await SoLoud.instance.init();` once before any `loadAsset`. `AmbientAudioService.init()` already has this line ready to uncomment.

## Notes

- Timers use the wall clock, so they stay correct if the app is backgrounded briefly. There are no background notifications yet. That would need `flutter_local_notifications`.
- Any focus time of 1 minute or more is logged, even if you reset early.

## Languages

20 languages live in `lib/l10n/lang/` (one file each, all keyed like `en.dart`):
English, Kurdish (Sorani), Kurdish (Kurmanji), Arabic, Persian, Turkish, Chinese (Simplified), Hindi, Spanish, French, Bengali, Portuguese, Russian, Urdu, Indonesian, German, Japanese, Korean, Vietnamese, Italian.

Sorani, Arabic, Persian and Urdu switch the layout to right-to-left. Any missing key falls back to English. To fix a translation, edit the value in that language's file.
