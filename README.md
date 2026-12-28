# MediAssist
### AI-Powered Multilingual Clinical Voice Intake & Smart OPD Consultation Platform

A mobile-first, ABDM-ready healthcare application built with **Flutter**, **Riverpod 3.x**, and **GoRouter**. MediAssist helps Indian OPD patients (and family members assisting them) speak their medical history in **10 Indian languages**, upload old prescriptions/lab reports for AI OCR extraction, manage family health records & medicine adherence, and share a structured, doctor-ready summary in seconds via time-limited **QR + PIN** or **Phone + OTP**.

- **Backend repository**: [Arogyavani-Backend](https://github.com/HamzaAliKhan794/Arogyavani-Backend)

---

## Key Capabilities

### Patient Portal
- **Role Selection Entry**: Opens on Role Selection (`#/role-selection`) with distinct **Sign In** (`?mode=signin`) and **Create New Account** (`?mode=signup`) flows.
- **Full 10-Language Localization**: English + **9 Indian languages** (Hindi, Gujarati, Bengali, Marathi, Kannada, Malayalam, Punjabi, Tamil, Telugu) backed by **769–772 translated UI keys per language** (`app_translations_map.dart`), reactive switching, and matching BCP-47 speech codes. Brand name `MediAssist` and clinical acronyms (`OPD`, `ABHA`, `QR`, `SOAP`, `Rx`) stay consistent.
- **Multilingual Clinical Voice Intake & AI Scribe**: Captures real voice audio, runs multilingual STT + clinical structuring via Gemini (`gemini-3.5-flash-lite` / `gemini-3.1-flash-lite`), and generates a doctor-ready SOAP report with expandable spoken transcript.
- **Document Upload & Gemini Vision OCR**: Uploads PDFs/photos (to private Supabase Storage in cloud mode), runs Vision OCR extraction, and merges extracted medications & lab parameters into the clinical summary.
- **Family Profiles (Proxy Accounts)** *(Phase 2)*:
  - Header **Profile Switcher Pill** to add, edit, delete, and switch between `Self` and family members (`Mother`, `Father`, `Spouse`, `Child`, `Sibling`, `Grandparent`, `Other`) with age, gender, blood group, allergies, chronic conditions, and optional ABHA number.
  - Amber **Proxy Safety Banner** on the dashboard and red allergy callout on the clinical report so caregivers never log symptoms under the wrong person.
- **Appointments & Medicine Reminders** *(Phase 2)*:
  - Tabbed **Appointments | Reminders** sheet (from `Explore MediAssist` → `Reminders` or the calendar icon in `#/records`) synced to Supabase DB in real-auth mode and `localStorage` in showcase mode.
  - Upcoming vs. Past & Cancelled appointment grouping, visit types, date/time pickers, family-member tags, and one-tap `Mark Completed` / `Cancel`.
  - Structured medicine reminders with dosage, dose time picker, frequency & meal-timing chips, pause/resume toggle, one-tap **`Mark Taken`** (`Taken today at HH:MM`), and direct creation from any prescription's `Set Reminder` button.
- **Unified Records Timeline (`#/records`)** *(Phase 2)*:
  - Default `Timeline` tab chronologically grouping **Appointments**, **OPD Visits**, **AI Summaries**, **Lab Reports** (highlighting abnormal labs in red), **Prescriptions**, and **Uploaded Documents** under date headers with a vertical rail and category filter chips.
  - In real-auth mode (`USE_MOCK_AUTH=false`), directly hydrates from `GET /api/v1/patient/timeline` with a cloud sync status strip, manual refresh, error retry, and record deduplication across devices.
- **Time-Limited Doctor QR Pass**: Generates dynamic single-session QR code + PIN (`AV-XXXX`), configurable share scope/duration, single-active-grant enforcement, live access audit log, and instant revocation.
- **Explore MediAssist Services** *(Phase 3)*: Find Doctors (saved physician directory), Nearby Hospitals (live GPS OpenStreetMap lookup), Govt Health Schemes (with quick PM-JAY eligibility check), Emergency SOS (`tel:` links for 108/112/1075/102 + saved emergency contact), and AI Health Assistant (`/api/gemini-chat`).
- **DPDP Act 2023 Privacy & Consent**: Expandable DPDP notice, one-click JSON health archive download (`mediassist_health_archive.json`), and local/account erasure controls.

### Doctor Terminal
- **Live OPD Queue & Clinic Pilot Metrics**: Clean-slate queue (no hardcoded demo patient records) surfacing voice intakes and uploaded OCR prescriptions/labs.
- **QR Optical Scanner & Phone + OTP Fallback**: Live webcam QR scanning (with `jsQR` fallback for Safari/Firefox), dynamic PIN verification (rejects revoked/expired passes), and real Phone + OTP lookup API wiring when `USE_MOCK_AUTH=false`.
- **Doctor-Ready Summary View**: Patient info banner (including active proxy family member & allergies), chief complaints, HPI, merged OCR records, and consultation preferences.

---

## Tech Stack

- **Framework**: Flutter 3.x & Dart 3.x (Web, Android, iOS, Desktop)
- **State Management**: Riverpod 3.x (`Notifier` & `NotifierProvider`)
- **Routing**: `go_router` 14.x with role-aware patient/doctor guards
- **Networking**: `dio` with auth token, request ID, and PII-sanitized logging interceptors
- **QR & Formatting**: `qr_flutter`, `intl`
- **Local Web Server**: `web_server.js` (serves `build/web` and proxies `/api/gemini-chat` reading `GEMINI_API_KEY` from env, `gemini_config.json`, or sibling gitignored `../backend/.env`)

---

## Application Routes

```text
/                              Splash Screen -> always routes to /role-selection
/role-selection                Choose Patient or Doctor portal
├── Patient Flow
│   ├── /patient-portal        Entry (Sign In vs Create New Account)
│   ├── /phone-auth            ?mode=signin | ?mode=signup
│   ├── /otp-verification      OTP verification
│   ├── /patient-dashboard     Home, Family Switcher, Proxy Banner, AI Intake, Quick Access, Explore
│   ├── /ai-scribe             AI processing screen
│   ├── /clinical-report       ?summary_id=<uuid> Doctor-ready SOAP report + merged OCR
│   ├── /records               Unified Timeline (default), All, OPD Visits, Labs, Rx, Uploaded Docs
│   │   ├── /records/opd-visits
│   │   ├── /records/lab-reports
│   │   ├── /records/prescriptions
│   │   ├── /records/upload
│   │   ├── /records/preview
│   │   ├── /records/doctor-qr
│   │   ├── /records/configure-share
│   │   └── /records/access-status
│   └── /patient/profile       Health profile, vitals, medical history & Family Profiles card
│       ├── /patient/edit-profile
│       ├── /patient/settings
│       ├── /settings/notifications
│       ├── /settings/language
│       ├── /settings/privacy  DPDP notice, export & erasure
│       └── /settings/help
└── Doctor Flow
    ├── /doctor-portal
    ├── /doctor-dashboard      Live OPD queue & Clinic Pilot Metrics
    ├── /doctor/scan-qr        Camera QR / dynamic PIN / Phone + OTP lookup
    ├── /doctor/profile
    ├── /doctor/settings
    ├── /doctor/consultation-preferences
    ├── /doctor/notifications
    └── /doctor/help
```

---

## Dual-Mode Auth (Showcase vs. Real Cloud Sync)

- **Showcase / Dev Mode (`USE_MOCK_AUTH=true`)**: Runs immediately without SMS setup; persists profile, family members, appointments, reminders, records, and language locally in browser `localStorage` via `LocalStorageBridge`.
- **Real Cloud Mode (`USE_MOCK_AUTH=false`)**: Uses Supabase Phone + OTP authentication and syncs every feature across multiple devices through FastAPI + Supabase PostgreSQL + private Storage buckets.

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (>= 3.3.0)
- Node.js (to run `web_server.js` for the built web bundle)
- Running [Arogyavani-Backend](https://github.com/HamzaAliKhan794/Arogyavani-Backend) on `http://localhost:8000` (optional for showcase mode; required for real-auth mode & OCR)

### Build & Run Locally (Web)

```powershell
# 1. Clone & install dependencies
git clone https://github.com/HamzaAliKhan794/Arogyavani.git
cd Arogyavani
flutter pub get

# 2. Build web bundle (Dev / Showcase mode)
flutter build web `
  --dart-define=USE_MOCK_AUTH=true `
  --dart-define=SUPABASE_URL=https://<your-project>.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=<your-publishable-key> `
  --dart-define=API_BASE_URL=http://localhost:8000

# Remove stale service worker during local development
Remove-Item -Path build\web\flutter_service_worker.js -ErrorAction SilentlyContinue

# 3. Serve on http://localhost:8080 (also accessible on your LAN IP)
node web_server.js
```

For **real 2-device cloud sync** (after enabling Phone Auth in Supabase Dashboard), swap `--dart-define=USE_MOCK_AUTH=false` and point `API_BASE_URL` to your HTTPS backend URL.

---

## Quality Checks

```powershell
flutter analyze --no-fatal-infos
flutter test
```

> All core Phase 1, Phase 2, and Phase 3 flows (including 10-language Gujarati/English checks, Family Profiles, Appointments & Reminders, Unified Timeline, OCR upload, and Doctor QR/PIN flow) are verified with **0 errors, 0 console errors on load, and 0 overflows** on both desktop (`1280×719`) and mobile (`390×844`).

---

## Remaining Launch Checklist (External Steps)

- [ ] Enable **Phone Auth** in Supabase Dashboard (free Test Phone Numbers or Twilio/MSG91) and rebuild with `USE_MOCK_AUTH=false`
- [ ] Deploy frontend & backend on **HTTPS** (or build Android APK) so mobile mic, GPS, and live camera QR work outside `localhost`
- [ ] Rotate shared API/DB keys before opening to real patients
- [ ] Run **5+ real-device phone audio tests** (Hindi, English, Hinglish) and **doctor clinical review** of 20–30 AI summaries
- [ ] Register **ABDM/ABHA sandbox credentials** (`sandbox.abdm.gov.in`) for Phase 1.5
