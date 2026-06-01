# MacroScope

**See what you eat. Stay safe, stay strong.**

MacroScope is a Flutter nutrition tracker that combines AI-powered food logging with ingredient safety analysis. Scan nutrition labels, log meals in plain English, track daily macros, and check packaged foods against regional safety databases — all with offline-first storage and cloud sync when you're online.

---

## Features

### Dashboard
- Apple Fitness–style progress rings for **calories** and **protein**
- Editable daily goals (calories, protein, water)
- Recent food log with edit and delete
- Streak tracking and confetti when you hit your protein goal

### Food Logging
- **Scan** — Photograph a nutrition label; Gemini extracts macros and ingredient analysis
- **Type** — Describe what you ate in natural language; AI parses it into log entries
- **Custom** — Save your own recipes with per-serving macros

### Safety Scanner
- Offline ingredient checker powered by ML Kit OCR
- Cross-references ingredients against a bundled database of harmful additives
- Region-aware flags (USA, UK, EU, India) for banned or restricted substances
- Halal compliance checks

### Auth & Sync
- Firebase Authentication (email/password)
- Local-first storage with Hive — the app works without internet
- Background sync to Firestore when connectivity is available

---

## Tech Stack

| Layer | Technology |
|-------|------------|
| Framework | Flutter (Dart 3.10+) |
| State management | Riverpod |
| Local storage | Hive |
| Backend | Firebase Auth + Firestore |
| AI | Google Gemini (`gemini-2.5-flash`) |
| OCR | Google ML Kit Text Recognition |
| Camera / scanning | `camera`, `mobile_scanner` |

---



## Getting Started

### 1. Clone and install dependencies

```bash
git clone https://github.com/<your-username>/macroscope.git
cd macroscope
flutter pub get
```

### 2. Configure environment variables

Create a `.env` file in the project root:

```env
GEMINI_API_KEY=your_gemini_api_key_here
```

> **Note:** `.env` is gitignored. Never commit API keys. For production, proxy Gemini calls through a backend (see [hosting.md](hosting.md)).

### 3. Set up Firebase

**Android** — Place your `google-services.json` in `android/app/`. A development config may already be present; replace it with your own Firebase project file for production.

**iOS** — Add `GoogleService-Info.plist` to `ios/Runner/` via Xcode.

**Firestore rules** — Ensure authenticated users can read/write their own data under `users/{uid}/`.

The app initializes Firebase in `main.dart` and degrades gracefully if setup is missing, but auth and sync require a valid configuration.

### 4. Run the app

```bash
# List available devices
flutter devices

# Run on a connected device or emulator
flutter run
```

For a release build:

```bash
flutter build apk --release   # Android
flutter build ios --release   # iOS (requires macOS + Xcode)
```

---

## Project Structure

```
lib/
├── main.dart                 # Entry point, Firebase/Hive init, auth gate
├── core/
│   ├── constants/            # Colors, text styles, API config
│   ├── theme/                # Dark theme (default)
│   ├── utils/                # Formatters, validators, snackbar helpers
│   └── services/             # Gemini, Hive, sync, ingredient safety
├── features/
│   ├── auth/                 # Login, signup, auth controller
│   ├── dashboard/            # Home screen, progress rings, food logs
│   ├── scanner/              # Camera scanner, barcode, safety scanner
│   ├── logger/               # Natural language food input
│   └── profile/              # Settings and preferences
└── models/                   # Food logs, analysis results, user settings
```

The codebase follows a **feature-first** layout with shared services in `core/`.

---

## How It Works

```
┌─────────────────────────────────────────────────────────┐
│                      MacroScope App                      │
├─────────────────────────────────────────────────────────┤
│  Scan (Gemini)    Type (Gemini NLP)    Safety (ML Kit)  │
│  Custom recipes   Progress tracking    Streak & goals   │
├─────────────────────────────────────────────────────────┤
│              Hive (local, offline-first)                 │
│              ↕ sync when online ↕                        │
│              Firebase Auth + Firestore                   │
└─────────────────────────────────────────────────────────┘
```

1. Food logs are written to Hive immediately so logging works offline.
2. Items pending upload sit in a `sync_queue` box.
3. When connectivity returns, `SyncService` pushes local changes and pulls remote updates (cloud wins on conflict).

---



