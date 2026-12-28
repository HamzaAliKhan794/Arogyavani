# MediAssist
### AI-Powered Clinical Voice Intake & Smart OPD Consultation System

A modern, ABDM-aligned cross-platform healthcare application built with **Flutter**, **Riverpod 3.x**, and **GoRouter**. MediAssist bridges the patient-doctor communication gap in busy outpatient departments (OPDs) by converting natural multilingual patient voice input into doctor-ready clinical SOAP notes, managing encrypted digital health records, and enabling secure, time-limited QR access sharing.

---

## 🌟 Key Capabilities

### 🩺 Patient Journey
- **Multilingual Clinical Voice Intake**: Speaks naturally in **10 Indian languages** (English, Hindi, Gujarati, Bengali, Marathi, Kannada, Malayalam, Punjabi, Tamil, Telugu) with real-time audio waveform visualization, preview playback, and matching BCP-47 speech codes. Full UI localization (**769–772 translated keys per language** via `tr(...)` and `app_translations_map.dart`), preserving `MediAssist` and clinical acronyms.
- **AI Medical Scribe**: Powered by Google Gemini (`gemini-3.5-flash-lite` with `gemini-3.1-flash-lite` fallback) for multilingual speech-to-text and clinical structuring of Chief Complaints, History of Present Illness (HPI), and Provisional Assessments.
- **Doctor-Ready Clinical Summary**: Clean, structured physician-grade report with provisional clinical plans, merged OCR records, active proxy family member / allergy callouts, and expandable spoken transcripts.
- **Unified Records Timeline & Encrypted Health Vault**: Default `Timeline` tab in `/records` chronologically combining OPD visits, appointments, AI summaries, diagnostic lab reports with out-of-range panic indicators, digital prescriptions, and uploaded documents. Directly hydrates from `GET /api/v1/patient/timeline` in real-auth mode with sync status, refresh, retry, and cross-device deduplication.
- **Clinical Document Upload & Vision OCR**: Camera / Gallery / Files picker uploading to private Supabase Storage (in cloud mode) with Gemini Vision OCR extraction that merges medications and lab parameters into clinical summaries.
- **Family Profiles (Proxy Accounts)**: Header profile switcher pill and `/patient/profile` management card to add, edit, delete, and switch between `Self` and family members (`Mother`, `Father`, `Spouse`, `Child`, `Sibling`, `Grandparent`, `Other`) with an amber proxy safety banner displaying active allergies and one-tap `Switch to Self`.
- **Appointments & Medicine Reminders**: Tabbed **Appointments | Reminders** sheet (accessible from `Explore MediAssist` → `Reminders` or `/records`) synced to Supabase DB in real-auth mode and `localStorage` in showcase mode — featuring Upcoming vs. Past grouping, visit-type/frequency/meal-timing chips, date/time pickers, pause/resume toggles, one-tap `Mark Taken` (`Taken today at HH:MM`), and structured reminder creation directly from Prescriptions.
- **Explore MediAssist Services**: Saved physician directory (`Find Doctors`), live GPS nearby hospitals (`OpenStreetMap`), government health schemes with quick PM-JAY eligibility check, one-tap Emergency SOS (`108` / `112` / `1075` / `102` + emergency contact), and Gemini-backed AI Health Assistant (`/api/gemini-chat`).
- **Time-Limited Doctor Access Pass**: 15-minute countdown QR code (`qr_flutter`) with dynamic single-session PIN (`AV-XXXX`), single-active-grant enforcement, live access audit log, and instant revocation controls.
- **ABDM Digital Health Profile & DPDP Privacy**: Copyable ABHA ID card, vitals row (gracefully displaying `—` when unset), emergency contact, expandable DPDP Act 2023 privacy notice, JSON health archive export, and account/local erasure controls.

### 👨‍⚕️ Clinician Terminal Journey
- **Doctor Consultation Hub**: Clean-slate live OPD queue (no hardcoded demo patient records) surfacing voice intakes and uploaded OCR prescriptions/labs, plus consultation token counters and Clinic Pilot Metrics.
- **Doctor QR Optical Scanner & Phone + OTP Lookup**: Live webcam QR scanning (with `jsQR` Safari/Firefox fallback), dynamic PIN verification (rejecting revoked/expired passes), Phone + OTP lookup API wiring in real-auth mode, and decrypted single-session consultation modal.
- **Terminal Preferences**: Configurable consultation slot pacing (10 / 15 / 20 min), auto-expand SOAP summary toggles, and emergency triage prioritization.
- **Clinical Escalation Alerts**: Dedicated notification switches for critical STAT panic-range lab values and emergency distress arrivals.

---

## 🏗️ Architecture & Tech Stack

- **Framework**: Flutter 3.x & Dart 3.x (Web, Android, iOS, Desktop)
- **State Management**: Flutter Riverpod 3.x (`Notifier` & `NotifierProvider`)
- **Navigation & Routing**: `go_router` 14.x with strict role-aware patient/doctor route separation
- **Networking & Dual-Mode Sync**: `dio` (with auth, request ID & PII-sanitized logging interceptors) syncing with FastAPI/Supabase when `USE_MOCK_AUTH=false`, with browser `localStorage` fallback when `USE_MOCK_AUTH=true`
- **Localization**: Static 9-Indian-language dictionary (`app_translations_map.dart`, 769–772 keys/language) + global `tr(...)` helper
- **Design System**:
  - Primary Clinical Teal: `#0B5D6E`
  - Medical Blue: `#1A73E8`
  - Emerald Success: `#059669`
  - Warning Amber: `#D97706`
  - Coral Error / Emergency: `#DC2626`
  - Clean Off-White Surface: `#F8FAFC`
- **QR Generation & Scanning**: `qr_flutter`, Web camera + `jsQR` fallback
- **Date Formatting**: `intl`
- **Web Server Proxy**: `web_server.js` (serves `build/web` and proxies `/api/gemini-chat`)

---

## 📱 Application Flow & Routes

```
[Splash Screen (/)]
        │
  [Role Selection (/role-selection)]
   ├── Patient Pathway
   │     ├── Patient Portal (/patient-portal)
   │     ├── Phone Authentication (/phone-auth?mode=signin|signup)
   │     ├── OTP Verification (/otp-verification)
   │     └── Patient Dashboard (/patient-dashboard)
   │           ├── Clinical Voice Intake (Modal Sheet)
   │           ├── AI Scribe Processing (/ai-scribe)
   │           ├── Doctor-Ready Clinical Report (/clinical-report?summary_id=<uuid>)
   │           ├── Medical Records Vault (/records — Unified Timeline default)
   │           │     ├── OPD Visits History (/records/opd-visits)
   │           │     ├── Diagnostic Lab Reports (/records/lab-reports)
   │           │     ├── Digital Prescriptions (/records/prescriptions)
   │           │     ├── Document Upload (/records/upload)
   │           │     └── Document Preview & Tagging (/records/preview)
   │           ├── Doctor Access Pass QR (/records/doctor-qr)
   │           │     ├── Share Configuration (/records/configure-share)
   │           │     └── Share Access Audit Logs (/records/access-status)
   │           └── Patient Profile & Settings (/patient/profile)
   │                 ├── Edit Personal Information (/patient/edit-profile)
   │                 ├── Account & Security Settings (/patient/settings)
   │                 ├── Notification Preferences (/settings/notifications)
   │                 ├── Language & Speech Preferences (/settings/language)
   │                 ├── Privacy, Consent & Vault (/settings/privacy)
   │                 └── Help & National Helplines (/settings/help)
   │
   └── Doctor Terminal Pathway
         ├── Doctor Portal (/doctor-portal)
         └── Doctor Dashboard (/doctor-dashboard)
               ├── Doctor QR Optical Scanner (/doctor/scan-qr)
               ├── Doctor Clinical Profile (/doctor/profile)
               ├── Doctor Account Settings (/doctor/settings)
               ├── Consultation Pacing Preferences (/doctor/consultation-preferences)
               ├── Doctor Notification Settings (/doctor/notifications)
               └── Doctor Clinical Guide & Support (/doctor/help)
```

---

## 🧪 Testing & Code Quality

The codebase maintains **100% clean static analysis** and a comprehensive automated test suite:

```bash
# Run static analysis
flutter analyze

# Run all 48 automated test cases across 7 development phases
flutter test

# Build for Web
flutter build web --no-tree-shake-icons
```

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (>= 3.3.0)
- Dart SDK (>= 3.3.0)

### Installation
```bash
# Clone the repository
git clone https://github.com/HamzaAliKhan794/Arogyavani.git
cd Arogyavani

# Install dependencies
flutter pub get

# Run on Chrome / Web
flutter run -d chrome

# Or build & serve the web bundle (USE_MOCK_AUTH=true for localStorage showcase, false for live Supabase cloud sync)
flutter build web --dart-define=USE_MOCK_AUTH=true --dart-define=SUPABASE_URL=<url> --dart-define=SUPABASE_ANON_KEY=<key> --dart-define=API_BASE_URL=http://localhost:8000
Remove-Item -Path build\web\flutter_service_worker.js -ErrorAction SilentlyContinue
node web_server.js

# Or run on connected mobile device / emulator
flutter run
```

---

## 🔒 Security & Privacy Notice
All patient and doctor records included in this repository are **fictional archetypes** designed for clinical evaluation. No real personal health information (PHI) or live ABDM production keys are contained in this codebase.
