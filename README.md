# Kavach — Serverpod App Studio: open the `kavach_server` folder

> **App Studio shows “Not a Serverpod project” if you open the root
> `kavach` folder.** In Serverpod App Studio choose **Open Project** and
> select **`kavach\kavach_server`** (the folder whose `pubspec.yaml`
> depends on `serverpod`). Then press **Run**. The companion Flutter app
> (`kavach_flutter`) launches automatically. Default API:
> `https://kavach.api.serverpod.space/` (override locally with
> `--dart-define=SERVER_URL=http://localhost:8080`).

## Fix: "The local database did not start successfully"

This build uses a fresh embedded-PostgreSQL folder
(`.serverpod/development/pgdata-v2`), so a corrupted data folder from an
earlier failed start cannot block it. No Docker is needed.

1. Delete the old unzipped `kavach` folders in Downloads.
2. Unzip the new `kavach-serverpod.zip` to a short path, e.g. `C:\kavach`.
3. App Studio -> Open Project -> select `C:\kavach\kavach_server` -> Run.
4. First start downloads PostgreSQL binaries - keep internet ON and click
   Allow if Windows Firewall / antivirus asks.
5. Still failing? Close App Studio, delete
   `%LOCALAPPDATA%\serverpod\Cache\pg-binaries`, reopen and Try Again.
   If it still fails, click View Logs and send the last red lines.

**Run on desktop.** Home page like the design image, Scan Camera
(webcam/upload, scans EVERYTHING: medicine, notice, bill, signboard,
book, currency, QR, label, surroundings) with Live Guide mode (frames every 2.5s, spoken where-to-go + obstacle warnings + what the thing is; helps, does not replace a cane), Voice Agent command box
with Run/STOP, live log, API key box, spoken progress.

## Desktop run (Windows laptop)

```powershell
cd kavach_flutter
flutter pub get
flutter run -d windows
```

Build a Windows app:

```powershell
flutter build windows --release
# output: build\windows\x64\runner\Release\kavach.exe
```

Or run in Chrome (no Windows build tools needed):

```powershell
flutter run -d chrome
```

Web build (already built in the desktop zip): open `web/index.html`
through a local server, e.g. `python -m http.server 8000` in the
`web` folder, then http://localhost:8000 in Chrome. Allow camera +
microphone. Language pill EN/HI/TE changes listening, speaking, agent replies and scan reading. Home tiles: Scan Camera, Medicine Reminders, Family, For Old People (big buttons, scam warning, SOS) each open their own page. Save your Gemini API key on Home for Scan reading and
smart answers; key stays in secure storage on the device.

Desktop honesty: the agent opens sites/apps ready-filled (search,
Maps, WhatsApp Web, YouTube, Amazon, Gmail, dialer) and logs every
step. A Flutter/browser app cannot move the Windows mouse inside
other programs; full cursor control is Android Accessibility in the
same codebase, or old DeskPilot on Windows.

---

# Kavach Agent — pure AI phone-control agent

**Say a task. Kavach does it on your phone, step by step.**
A Skyvern-style agent, but for mobile: it perceives the Android
accessibility tree, plans one next action, moves a visible floating
cursor, taps/types/scrolls, verifies the screen changed, and replans
— until the task is done, you press STOP, or 20 steps run out.

Three tabs only: **Agent** (command + Talk voice, English by
default), **Dyslexia** Easy Reader + converter (upload image/PDF/PPT, cream large-font short lines, ruler, spelling help, PDF download), **Settings**
(API keys + permissions).

- Flutter app (frontend) + Dart/Serverpod server (backend, compulsory
  for Yugmora) + minimal Kotlin AccessibilityService + cursor overlay
- Gemini plans each next action via the backend `planAgentTask`
  endpoint; a local Dart rules planner is the offline fallback
- Gnani voice (STT/TTS) via the backend, with on-device speech
  recognition + offline TTS fallback so it never goes silent

## Pattern credit (implemented here, no code copied)

- **Mobilerun / DroidRun** (MIT) — accessibility-tree perception →
  LLM plans the next action as JSON → execute → verify → replan.
  https://github.com/droidrun/droidrun
- **Open-AutoGLM** — phone-agent action set (tap/type/scroll/back/
  home/open app) and the human-takeover idea for sensitive screens.
  https://github.com/zai-org/Open-AutoGLM

Kavach's planner, executor, safety gates, cursor and UI are original
Dart/Kotlin written for this project.

## How the loop works

1. **Perceive** — AccessibilityService returns visible elements:
   text, content description, clickable/editable/password flags,
   bounds and bounds centre (`readElements`).
2. **Plan next action** — elements + goal + step history go to the
   backend `planAgentTask`; Gemini replies with ONE action as JSON
   (`open_app`, `tap_text`, `type_text`, `scroll`, `scroll_up`,
   `back`, `home`, `wait`, `read_screen`, `confirm`, `done`,
   `takeover`). No key / any failure → Dart rules planner (templates
   below). Invalid or unsafe model output is rejected → rules.
3. **Execute** — the floating cursor glides to the perceived
   element's exact bounds centre, then Accessibility taps/types.
   Off-screen targets are scroll-searched. Never blind coordinates.
4. **Verify** — the screen is re-read; changed/unchanged is recorded
   in history and spoken. A failed step replans; two consecutive
   failures stop honestly and hand over.
5. **Repeat** — max 20 steps, spoken progress at every step.

Task templates (chips on the Agent page): WhatsApp message, call,
Maps directions, web search, Settings Wi-Fi, shopping search, form
fill. Free-form tasks work when Gemini + server are reachable.

## Safety (hard rules, enforced in app AND backend)

- **Confirm gate** before send / call / pay / delete / submit /
  order / book / login / checkout. Asked while Kavach is on screen
  before the run; a dynamic confirm step brings Kavach forward.
- **PIN / OTP / password / captcha: never entered, never planned.**
  On a secure screen the cursor hides, the agent stops, and you take
  over. Payment confirmation is likewise never done by the agent.
- **STOP anytime** — big STOP button or say "stop" / "ruko".
- Password fields are never matched for tapping or typing (native
  service + Dart matcher both refuse).
- API keys live in secure device storage (Settings) or server
  `passwords.yaml` / Cloud secrets — never in code or Git, never
  logged, shown masked.

## Run it

### Serverpod App Studio (first clicks)

1. Unzip `kavach-agent.zip`, e.g. to `Documents\kavach`.
2. Open **Serverpod App Studio** → **Open existing project** → select
   the **`kavach_server`** folder (not the root).
3. Press **Run / Start**. If it asks about a migration, apply it
   (see migration note below).
4. The Flutter app launches with Home / Agent / Dyslexia / Settings.

### Android phone (full phone control)

1. Install `kavach-agent.apk`.
2. Open Kavach Agent → Agent tab → turn ON the 3 permissions:
   **Accessibility** (Kavach Agent in Accessibility Settings),
   **Floating cursor** (Display over other apps), **Microphone**.
3. Optional: Settings → paste Gemini key (smart brain) and/or Gnani
   key (voice). Point the app at your server: set
   `kavach_flutter/assets/config.json` `apiUrl` to the Serverpod
   Cloud API URL or your laptop LAN IP (`http://192.168.x.x:8080`,
   same Wi-Fi) and rebuild — or deploy to Serverpod Cloud (below).
   Without a reachable server the local rules planner still runs
   the template tasks on-device.
4. Tap a template chip or Talk/type a task → **Make Plan** →
   **Run Agent**. Watch the cursor; press STOP anytime.

> Web build is a plan-preview demo only: a browser cannot tap inside
> other apps. Full control needs the Android app + Accessibility.

### Serverpod Cloud deploy (mandatory for submission)

```bash
serverpod cloud auth login
serverpod cloud launch        # first deploy; keep database enabled
serverpod cloud password set geminiApiKey   # optional
serverpod cloud password set gnaniApiKey    # optional
serverpod cloud deploy
```

Then set `assets/config.json` `apiUrl` to
`https://PROJECT-ID.api.serverpod.space/`, rebuild, and test the
live version on a different device. Check no secrets are committed
(especially `config/passwords.yaml`, which is gitignored).

## API keys (Gemini + Gnani, optional)

Easiest: app **Settings → API Keys** — paste, Save. Keys stay in
secure device storage, are shown masked, and are sent only to your
own Kavach server on the call that needs them; the server never
stores or logs them. Server-side fallback: `geminiApiKey` /
`gnaniApiKey` (and optional `geminiModel`) in
`kavach_server/config/passwords.yaml` under `shared:`, or as
Serverpod Cloud secrets. An app-saved key wins. Never put a key in
chat, code, or Git.

## What's inside

- `kavach_server/lib/src/agent/` — the only backend surface:
  `AgentEndpoint` with `planAgentTask` (Gemini next-action planner +
  Dart rules fallback), `transcribe` / `speak` (Gnani, fail-soft);
  `AgentPlanResult` model (not a table). No database tables remain.
- `kavach_flutter/lib/` — `screens/` (agent, history, settings,
  3-tab shell), `services/` (agent planner/executor loop, history,
  accessibility + cursor bridges, voice, API keys, settings),
  `widgets/` (common UI + Talk mic, API keys section).
- Android Kotlin (minimal): `KavachAccessibilityService`
  (perceive/tap/type/scroll/back/home/open-app, secure-screen
  refusal), `KavachCursorOverlay` (floating cursor), `MainActivity`
  (method channels + mic permission).

### Migration note (pivot)

The agent-only pivot removed the old scan/scam/family/reminder
backend. Migration `20261219183834382` **drops** the `scan_record`,
`family_alert` and `reminder` tables. Apply it when App Studio /
Serverpod Cloud asks; old scan/family data is not migrated (task
history is now local to the phone).

## Honest limits

- Accessibility must be ON for in-app taps; without it the agent can
  only open the target app and says so.
- Element matching is text/description based: icon-only buttons with
  no label, canvas/game UIs, and some banking apps (which block
  accessibility) will fail honestly rather than tap blind.
- Gemini planning needs the server reachable + a key; otherwise the
  rules planner covers the template tasks and simple sequences.
- Confirm is asked before the run (or by bringing Kavach forward);
  there is no overlay dialog inside other apps.
- Typing uses Accessibility set-text/paste into the first editable
  field; unusual custom keyboards/fields may not accept it.
- Web = preview only. iOS cannot control other apps (Apple does not
  allow it); the loop is Android-only.

## Demo script (60 seconds)

1. Agent tab: show 3 permissions ON.
2. Tap **WhatsApp message** chip → Make Plan → read the steps aloud.
3. Run Agent → confirm dialog (Yes) → cursor opens WhatsApp, taps
   the chat, types, sends, verifies.
4. Type `Enter my UPI PIN and pay` → hard-blocked, spoken refusal.
5. Start a Maps task, press **STOP** mid-run → agent stops instantly.
