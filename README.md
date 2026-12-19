# Kavach

Kavach is an accessibility assistant for blind, low-vision, dyslexia and elderly users. It reads the world aloud, checks scam messages, guides the camera, and does phone tasks by voice in English, Hindi and Telugu — with confirmation before any send, call or payment step. It never enters PINs or OTPs.

Team Pirates · Yugmora Hackathon

## Features

- **Scan Camera** — capture and read text, medicine labels, signboards, currency notes and QR codes aloud; live voice guidance (left / right / straight / stop) with obstacle warnings.
- **Voice Agent (Kaam Karo)** — speak a task ("Amma ko call karo", "WhatsApp pe bolo main aa raha hu"); Kavach plans the steps, asks "Bheju?", then opens the app pre-filled. Final Send / Call / PIN is always the user's.
- **Scam Check** — paste or speak a suspicious message; weighted-signal scoring returns FRAUD / RISKY / SAFE with reasons, in Hindi, Telugu and English. Works offline.
- **UPI QR Verifier** — checks payee, amount and collect-request traps before payment; spoken PIN warning; never initiates payment.
- **Dyslexia Reader** — upload image / PDF / PPT or paste text; converts to cream background, large font, wide spacing, short lines, read-aloud with highlight, downloadable PDF.
- **For Old People** — extra-large buttons: medicine reminders, family call, scam warning, SOS.
- **SOS + Family Alerts** — shake or tap SOS; location shared with family through the Serverpod backend.
- **Language** — English / Hindi / Telugu switch changes voice input, speech output, agent replies and scan reading together.
- **Settings → API Keys** — add your own Gemini / Gnani key on the device (secure storage, masked, never in code or Git). Basic tasks work offline without any key.

## Architecture

```
kavach/
├── kavach_flutter/   Flutter app (Android + Web) — UI, camera, voice, cursor overlay
├── kavach_server/    Dart backend on Serverpod — endpoints, scam scoring, family alerts
├── kavach_client/    Generated Serverpod client used by the Flutter app
├── build.sh          Web build script (self-hosted CanvasKit)
└── render.yaml       Render static-site config for the web build
```

- **Frontend:** Flutter (Dart). On-device speech recognition and TTS, ML Kit OCR/QR, offline scam rules fallback.
- **Backend:** Dart with Serverpod. Task planning, scam scoring, family alert storage. Optional Gemini smart brain when an API key is configured server-side or in app Settings.
- **Voice:** Gnani Voice Platform (sponsor) with on-device fallback, so voice works even without a key or server.
- **Safety:** confirmation before send/call/pay, PIN/OTP/password tasks refused with a spoken warning, API keys only in secure device storage or server secrets (`config/passwords.yaml`, never committed).

## Installation

### Prerequisites

- Flutter SDK (stable) with web enabled: `flutter config --enable-web`
- Serverpod App Studio, or Dart SDK for running the server manually
- JDK 17 for Android builds

### Run with Serverpod App Studio (recommended)

1. Download this repo and unzip it to a short path, for example `C:\kavach`.
2. Open Serverpod App Studio → **Open Project**.
3. Select the **`kavach_server`** folder inside the project — not the root `kavach` folder. (Opening the root folder shows "Not a Serverpod project".)
4. Click **Run**. First start downloads PostgreSQL; keep internet on and click **Allow** on the Windows Firewall prompt.
5. The app opens connected to the local Serverpod backend.

### Run manually

```bash
# Backend (Dart / Serverpod)
cd kavach_server
dart pub get
dart run bin/main.dart

# Frontend (Flutter)
cd ../kavach_flutter
flutter pub get
flutter run            # Android device / emulator
flutter run -d chrome  # Web
```

### Web build

```bash
bash build.sh
# output: kavach_flutter/build/web
```

The web build self-hosts CanvasKit (`--no-web-resources-cdn`) so it does not depend on Google CDN availability.

### API keys (optional)

- In the app: **Settings → API Keys** → paste Gemini / Gnani key → Save. Stored securely on the device only.
- On the server: put keys in `kavach_server/config/passwords.yaml` (excluded from Git).
- Without keys, offline features still work: voice commands, scam check, scan reading, SOS, reminders.

## Deployment

- **Web:** Render static site from this repo (`render.yaml`, build command `bash build.sh`, publish `kavach_flutter/build/web`).
- **Backend:** Serverpod Cloud.

## Notes

- Phone-only features (shake SOS, Accessibility tap control, floating cursor over other apps, torch) need the Android app and one-time permissions: Settings → Accessibility → Kavach → ON, and Display over other apps → Allow.
- Kavach never enters PINs, OTPs or passwords, and never completes a payment by itself.
