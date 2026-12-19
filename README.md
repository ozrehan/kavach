# Kavach — Yugmora Hackathon, Track 2: Superpowers in Your Pocket

**Eyes-free phone assistant for blind, low-vision, dyslexia (words look
jumbled) and elderly users.** Point the camera at a medicine strip, notice
or bill — or speak in Hindi/Telugu — and the app reads it aloud, warns
about scams by voice, and alerts family.

- Flutter app (frontend) + Dart/Serverpod server (backend) + PostgreSQL
- Gnani voice (Hindi/Telugu speech-to-text + text-to-speech), with offline
  device TTS fallback so the demo never goes silent
- Optional n8n webhook for family automation (side automation only —
  Serverpod is the compulsory backend)

## Open it in Serverpod App Studio (first clicks)

1. Unzip `kavach.zip` somewhere simple, e.g. `Documents\kavach`.
2. Open **Serverpod App Studio**. Choose **Open existing project** (not
   Create) and select the **`kavach_server`** folder inside the unzipped `kavach`
   folder (App Studio opens the folder whose pubspec depends on
   serverpod; opening the root folder gives "Not a Serverpod project").
3. Let App Studio finish installing its bundled toolchain / pub get.
4. Press **Run / Start**. Server starts, database migration applies, and
   the Flutter app launches. If it asks about a migration, apply it.
5. Test typed path first (demo safety net): type
   `OTP bhejo warna account band ho jayega` → **Check Karo** →
   red **FRAUD** screen + spoken warning + family alert (top-right icon).

> Phone note: on a real Android phone, `localhost` is the phone itself.
> Either deploy to Serverpod Cloud first (below) and point the app at the
> Cloud API URL, or set `kavach_flutter/assets/config.json` `apiUrl`
> to your laptop's LAN IP, e.g. `http://192.168.1.10:8080`, with phone and
> laptop on the same Wi-Fi. Camera OCR + mic need the real phone.

## Gnani key (voice)

Open `kavach_server/config/passwords.yaml`, under `shared:` replace
the placeholder:

```yaml
shared:
  gnaniApiKey: 'PASTE_YOUR_GNANI_KEY_HERE'   # <- your real key, only here
```

Never put the key in chat, code, or Git (`passwords.yaml` is gitignored).
Without a key the app still works: typed/camera checks run, replies use
offline device voice; only mic transcription needs Gnani.
At Serverpod Cloud deploy, add `gnaniApiKey` as a Cloud secret (below).

## Optional: n8n family automation

When a check is **RISKY/FRAUD**, the server fire-and-forget POSTs JSON to
your n8n webhook: `{verdict, summary, mode, language, createdAt, userName}`.
If the URL is missing/fails/times out (3s), it is silently skipped — the
core demo never breaks or slows. Serverpod stays the backend; n8n only
notifies family.

Setup:

1. In n8n, create a workflow: **Webhook** trigger (POST) → **IF**
   `{{$json.verdict}}` equals `FRAUD` → **WhatsApp / Telegram / Email**
   node to a family member ("Kavach FRAUD alert: {{$json.summary}}")
   → **Google Sheets** append-row node to log every alert.
2. Test with n8n's **test webhook URL** first ("Listen for test event"),
   trigger a FRAUD check in the app, confirm the JSON arrives.
3. Then activate the workflow, copy the **production webhook URL**, and
   paste it in `kavach_server/config/passwords.yaml`:

```yaml
shared:
  n8nWebhookUrl: 'https://your-n8n.example.com/webhook/xxxx'
  n8nWebhookSecret: ''   # optional; sent as X-Webhook-Secret header
```

4. On Serverpod Cloud, add `n8nWebhookUrl` (and `n8nWebhookSecret` if used)
   as Cloud secrets at deploy. Never commit a real URL/secret to Git.

## Deploy to Serverpod Cloud (mandatory for submission)

From the project root folder (or App Studio's Publish/Deploy):

```bash
serverpod cloud auth login
serverpod cloud launch        # first deploy; keep database enabled
serverpod cloud password set gnaniApiKey
serverpod cloud password set n8nWebhookUrl     # optional
serverpod cloud deploy        # redeploy after adding secrets / code changes
```

Your links: web `https://PROJECT-ID.serverpod.space/`,
API `https://PROJECT-ID.api.serverpod.space/`.
Set `kavach_flutter/assets/config.json` `apiUrl` to the API link,
rebuild/re-run the app, and test the live version on a different device.
Submit the Cloud link/project ID + GitHub repo link. Check no secrets are
committed (especially `config/passwords.yaml`).

## What's inside

- `kavach_server/lib/src/raksha/` — models (`ScanRecord`,
  `FamilyAlert` incl. optional `locationText`, `Reminder`,
  `RakshaResult`) + `RakshaEndpoint`: `checkText` (scam rules →
  SAFE/RISKY/FRAUD, Easy Read simplification, medicine expiry, saves
  record, family alert + optional n8n webhook), `sos` (alert + n8n),
  `addReminder`/`listReminders`/`deleteReminder`, `listHistory`,
  `listAlerts`, `markAlertSeen`, `transcribe`/`speak` (Gnani,
  fail-soft).
- `kavach_flutter/lib/` — 9 pages with bottom navigation
  (Home, Scan, Voice, SOS, Family) + Medicine, Easy Read, History,
  Settings. Every page has Back / Home / Repeat / Help easy options,
  large touch targets, text labels, semantics. No emojis in UI —
  Material icons + generated images (`assets/images/kavach_hero.webp`,
  `kavach_logo.webp`, graceful icon fallback).
- **Voice control of the whole app:** speak/type commands in
  Hindi/Hinglish/Telugu/English — "dawai scan karo", "QR scan karo",
  "note kitna hai", "board padho", "family kholo", "SOS madad karo",
  "call family", "phir se bolo", "dheere bolo", "bada text karo",
  "Telugu mein bolo", "settings kholo", "ghar jao". Unknown speech is
  treated as a message to scam-check.
- **Sensors (Track 2):** camera (ML Kit OCR + ML Kit barcode/QR
  scanning on device), microphone (Gnani STT/TTS + offline TTS),
  motion (accelerometer shake → SOS confirmation countdown with
  Cancel; toggle in Settings, default on; no-op on web), GPS
  (location attached only to SOS/FRAUD alerts after permission
  explanation; no continuous tracking; fail-soft if denied).
- **Reader features:** UPI QR Amount Reader (parses `upi://pay`
  receiver/amount/note, speaks amount + receiver, warns when amount
  is missing = collect-request risk or receiver looks personal;
  typed/paste UPI fallback; **never initiates payment**), Currency
  Note Reader (OCR-based denomination detection from printed
  numbers/Reserve Bank text — honest OCR, not an ML currency
  classifier; "not sure, closer" when uncertain; demo denomination
  buttons), Signboard/Bus Reader (OCR → big lines + numbers spoken,
  Easy Read display). All save to history via the server.
- Serverpod file storage for scan photos was **skipped on purpose**:
  OCR text + verdicts are stored, photos stay on device (privacy +
  demo reliability).
- `kavach_client/` — generated client. Never hand-edit generated code.

## 90-second demo script

1. **Blind mode**, eyes closed: say "dawai scan karo", scan a medicine
   strip → voice reads name + expiry. Add a reminder by voice/typing.
2. **UPI QR moment:** scan a payment QR → "250 rupaye ka payment Shop
   ko jayega" spoken before paying. Then paste a no-amount QR →
   collect-request warning.
3. **Easy Read mode**: scan a dense notice → short easy lines, read
   aloud, bigger text by voice ("bada text karo").
4. **Elder scam + SOS:** "OTP bhejo warna account band" → red FRAUD
   voice warning + family alert with location; shake phone → SOS
   confirm countdown → family alert (and n8n WhatsApp/Sheets if wired).

Close: "Camera, mic, motion and GPS — one phone, no reading needed.
Safety for blind, dyslexia and elders." Honest limits: it warns
before payment, never pays or blocks UPI; currency reading is
OCR-based; location only on SOS/fraud alerts.

## Troubleshooting: "runner cannot reach its VM service"

If App Studio shows Server/Database/App **Failed** with *"The server came
up, but the runner cannot reach its VM service"*, the server code itself
started — App Studio could not connect back to it on localhost. This is
almost always a Windows-side block, not an app crash:

1. Press **Try Again**. If Windows Firewall asks, click **Allow access**
   (tick both Private and Public networks).
2. Turn off any VPN, and pause third-party antivirus "network protection"
   for 10 minutes, then Try Again.
3. Close App Studio fully (check Task Manager for leftover `dart` /
   `serverpod` processes and end them — a stale server holding ports
   8080-8082/8090 causes this), reopen, open `kavach_server`, Run.
4. Still failing? Click **View Logs** and read the last red lines. Or run
   from a terminal to see the real error directly:

   ```powershell
   cd $HOME\Documents\kavach\kavach_server
   serverpod start
   ```

   If the terminal run works, the project is fine and only App Studio's
   connection is blocked (firewall/antivirus above).
