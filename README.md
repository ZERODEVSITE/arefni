# Arefni (عرّفني) 1.0.0 - by Zero Dev (zerodev.site)

Offline caller ID, call blocker, dialer and emergency directory for Egypt. Flutter + Kotlin. No internet permission, no ads, no emoji (custom vector icon library in `lib/icons`).

## Build with GitHub Actions
1. Push this folder to a GitHub repo (branch main).
2. Actions > "Build Arefni APK" runs automatically. It downloads the Cairo font, generates the Android project, overlays the native code from `android_overlay/`, and builds the release APKs.
3. Download the APK from the run's Artifacts.

## First run on the phone
Grant permissions, then set the app as default Phone app and Call screening app (Settings > Default apps).

## Icon library
- Source of truth: `lib/icons/icon_data.dart` (`kIcons`). Use `Ai('phone', size: 24, color: kBlue)`.
- Android in-call icons are generated from it: `python3 tools/gen_android_icons.py`.
- Browse all icons inside the app: More > Icon library.

## Honest limits (offline + Android rules)
- Names of unknown numbers come only from your contacts, your notes and your own spam list. Nothing can identify strangers offline.
- WhatsApp registration cannot be checked offline; the button opens the chat.
- Call recording: Android may capture only your voice on many devices (use speaker for both sides).
- SMS scan is read-only unless the app is the default SMS app.
- Emergency numbers and the built-in lists are in `lib/emergency_data.dart`; verify and edit as needed.
- This code was written without being compiled here; the first CI run may need small fixes.
