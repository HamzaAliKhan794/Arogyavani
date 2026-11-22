# Flutter Frontend Audit & Backend Integration Plan

**Target Application:** MediAssist (Flutter Client)  
**Target Backend:** MediAssist Backend (FastAPI + PostgreSQL / Supabase, Milestone 5.8 Checkpoint `9e04683`)  
**Audit Date:** November 22, 2026  
**Auditor:** Antigravity Senior Mobile & Healthcare Systems Architect  
**Document Path:** `docs/FLUTTER_BACKEND_INTEGRATION_AUDIT.md`  

---

## Executive Summary

This document presents a comprehensive, production-grade audit of the existing **MediAssist Flutter Application** (`AROGYAVANI MAIN`) and outlines an actionable integration roadmap against the **MediAssist FastAPI Backend** (`AROGYAVANI BACKEND`). The audit is strictly non-invasive: no application source code has been modified, no dependencies installed, and no backend assets altered.

Currently, the Flutter frontend represents a visually complete, thoroughly verified Material 3 clinical mobile application across all 7 planned UI phases. It passes static analysis with **0 errors/warnings** and satisfies all **48 automated unit and widget tests**. However, all data pipelines, authentication states, audio capture sessions, file uploads, optical scans, and AI report generations operate purely on **in-memory Riverpod state and simulated delays**.

Connecting this frontend to the Milestone 5.8 backend requires introducing an enterprise HTTP/networking layer, real Supabase Auth JWT token management, asynchronous job polling for Whisper speech-to-text and AI extraction, hardware-level audio recording and camera scanning, and Android network security configurations for local cleartext debugging.

---

## 1. Existing Frontend Architecture

### 1.1 Flutter & Dart Environment
- **Flutter Framework Version:** `3.47.4` (Channel: `stable`, Engine revision: `0e228ec8c8`)
- **Dart SDK Version:** `3.13.3` (Tools: `DevTools 2.60.0`)
- **Target Platforms:** Android, iOS, Web, Windows Desktop
- **Android Target SDK:** Defined via Flutter Gradle plugin (`minSdk = flutter.minSdkVersion`, `targetSdk = flutter.targetSdkVersion`, `Java 17 / JVM 17`)

### 1.2 Directory & Project Structure
The project follows a clean, modular **feature-first** organization:

```text
AROGYAVANI MAIN/
├── android/                        # Android native harness & manifests
├── ios/                            # iOS native harness & configurations
├── web/                            # Web runner, index.html, manifest.json
├── windows/                        # Windows native C++ desktop runner
├── test/                           # Automated test suite (8 test suites, 48 tests)
│   ├── core_widgets_test.dart
│   ├── phase2_auth_flow_test.dart
│   ├── phase3_dashboard_test.dart
│   ├── phase4_voice_intake_test.dart
│   ├── phase5_clinical_summary_test.dart
│   ├── phase6_records_and_sharing_test.dart
│   ├── phase7_profile_and_settings_test.dart
│   └── widget_test.dart
├── lib/
│   ├── main.dart                   # Application entrypoint & ProviderScope
│   ├── core/                       # Shared infrastructure & design system
│   │   ├── constants/
│   │   │   ├── app_colors.dart     # Clinical design tokens (Teal, Medical Blue, Slate)
│   │   │   ├── app_strings.dart    # Centralized UI string constants & branding
│   │   │   └── app_styles.dart     # Typography, card shadows, borders, radiuses
│   │   ├── router/
│   │   │   └── app_router.dart     # GoRouter centralized declarative router (24 routes)
│   │   ├── theme/
│   │   │   └── app_theme.dart      # Material 3 light theme configuration
│   │   └── widgets/                # Reusable clinical UI primitives
│   │       ├── arogyavani_badge.dart   (MediAssistBadge alias)
│   │       ├── arogyavani_card.dart    (MediAssistCard alias)
│   │       ├── dev_mode_banner.dart
│   │       ├── global_state_views.dart (Empty, Error, Logout dialogs)
│   │       ├── phone_text_field.dart
│   │       ├── primary_button.dart
│   │       ├── security_lock_footer.dart
│   │       ├── step_dots_indicator.dart
│   │       └── test_otp_banner.dart
│   └── features/                   # Domain features
│       ├── auth/                   # Role selection, Patient/Doctor portals, OTP
│       ├── clinical_summary/       # AI Scribe processing & Doctor-Ready Report
│       ├── dashboard/              # Patient dashboard, Hero intake card, Services
│       ├── doctor/                 # Doctor consultation hub & queue
│       ├── profile/                # Patient/Doctor profiles, Settings, Privacy, Help
│       ├── records/                # Records dashboard, Visits, Labs, Upload, QR share
│       ├── splash/                 # Brand launch splash & automatic router transition
│       └── voice_intake/           # Modal bottom sheet, Waveform, Mic recorder
└── pubspec.yaml                    # Package specification & dependencies
```

### 1.3 State Management & Routing Implementation
- **State Management:** `flutter_riverpod: ^3.5.0`
  - Utilizes modern `Notifier` and `NotifierProvider` classes for clean separation of concerns and immutable state propagation.
  - Active feature notifiers:
    1. `AuthNotifier` (`authProvider` in `lib/features/auth/providers/auth_provider.dart`)
    2. `VoiceIntakeNotifier` (`voiceIntakeProvider` in `lib/features/voice_intake/providers/voice_intake_provider.dart`)
    3. `ClinicalReportNotifier` (`clinicalReportProvider` in `lib/features/clinical_summary/providers/clinical_report_provider.dart`)
    4. `MedicalRecordsNotifier` (`medicalRecordsProvider` in `lib/features/records/providers/medical_records_provider.dart`)
    5. `ProfileNotifier` (`profileProvider` in `lib/features/profile/providers/profile_provider.dart`)
- **Routing Engine:** `go_router: ^18.1.3`
  - Fully declarative routing configured via `routerProvider` in `lib/core/router/app_router.dart`.
  - 24 registered distinct routes (`AppRoutes`), with clean separation between Patient journeys (`/patient-dashboard`, `/records/*`, `/patient/profile`) and Doctor journeys (`/doctor-dashboard`, `/doctor/scan-qr`, `/doctor/profile`).

---

## 2. Inventory of Existing Screens & UI Features

| Feature Module | Route Name | Screen File | Core Interactive Components |
|---|---|---|---|
| **Splash** | `/` | `splash_screen.dart` | Medical squircle cross icon, animated fade/scale, automatic 1.4s route advance. |
| **Role Selection** | `/role-selection` | `role_selection_screen.dart` | Patient vs Doctor selection cards, security lock footer. |
| **Doctor Portal Auth** | `/doctor-portal` | `doctor_portal_screen.dart` | Pre-configured clinician license (`MCI-88421-DEL`), single-tap sign in. |
| **Patient Portal Mode** | `/patient-portal` | `patient_portal_screen.dart` | Sign In vs Create Account gateway cards. |
| **Phone Auth** | `/phone-auth` | `phone_auth_screen.dart` | 10-digit mobile number input, format validation, dev warning banner. |
| **OTP Verification** | `/otp-verification` | `otp_verification_screen.dart` | 6-digit PIN input, clickable dev test OTP chip (`918957`), timer, resend CTA. |
| **Patient Dashboard** | `/patient-dashboard` | `patient_dashboard_screen.dart` | Hero voice intake card, ABHA chip, quick access grid, 4-stage workflow tracker, explore services. |
| **Doctor Dashboard** | `/doctor-dashboard` | `doctor_dashboard_screen.dart` | Dr. Rajesh Sharma queue, consultation room badge, quick scan pass tile, logout dialog. |
| **Clinical Voice Intake** | *(Modal Bottom Sheet)* | `clinical_voice_intake_sheet.dart` | Waveform visualizer, mic button, recording/playback states, simulated audio timer. |
| **AI Scribe Processing** | `/ai-scribe` | `ai_scribe_processing_screen.dart` | 3-stage animated checklist (Upload, Faster-Whisper STT, SOAP structuring), progress circle. |
| **Clinical Report** | `/clinical-report` | `clinical_report_screen.dart` | Token switcher (#12, #13, #14), Chief Complaints, HPI, Provisional Assessment, Recommendations, Spoken Transcript. |
| **Records Dashboard** | `/records` | `medical_records_dashboard_screen.dart` | Vault metric chips, category tabs (All, Visits, Labs, Rx, Docs), Quick Action CTAs. |
| **OPD Visits History** | `/records/opd-visits` | `opd_visits_screen.dart` | Chronological consultation timeline cards, visit status badges, diagnosis chips. |
| **Lab Reports** | `/records/lab-reports` | `lab_reports_screen.dart` | Diagnostic report cards, test parameter tables, out-of-range critical panic indicators. |
| **Prescriptions** | `/records/prescriptions` | `prescriptions_screen.dart` | Digital Rx slips, active medications, dosage/frequency tags, digital signature badge. |
| **Document Upload** | `/records/upload` | `medical_document_upload_screen.dart` | File selector sheet (Camera, Gallery, PDF), category picker, metadata draft form. |
| **Document Preview** | `/records/preview` | `document_preview_screen.dart` | Document visualizer, tag editor, metadata confirmation, save to vault SnackBar. |
| **Doctor QR Generator** | `/records/doctor-qr` | `doctor_qr_screen.dart` | Live 15-minute countdown timer, `qr_flutter` code generator, 6-character access PIN, emergency SOS. |
| **Share Configuration** | `/records/configure-share`| `share_configuration_screen.dart` | Scope toggles (SOAP, Visits, Labs, Rx, Docs), duration selector, PIN security switch. |
| **Share Access Status** | `/records/access-status` | `share_access_status_screen.dart` | Real-time countdown clock, doctor review status, audit trail log, instant revocation CTA. |
| **Doctor QR Scanner** | `/doctor/scan-qr` | `doctor_qr_scanner_screen.dart` | Custom laser viewfinder animation, simulated scan trigger, manual PIN dialog, decrypted summary sheet. |
| **Patient Profile** | `/patient/profile` | `patient_profile_screen.dart` | ABHA card with copy button, vitals row (Height, Weight, Blood Group), navigation items, Sign Out. |
| **Edit Personal Info** | `/patient/edit-profile` | `edit_personal_info_screen.dart` | Form validation for name, email, DOB, blood group, emergency contact, home address. |
| **Account & ABHA** | `/patient/settings` | `patient_account_settings_screen.dart`| ABHA ID status, biometric screen lock toggle, data export, delete account danger zone. |
| **Notification Prefs** | `/settings/notifications`| `notification_preferences_screen.dart`| Push, SMS, WhatsApp toggles for appointment alerts, lab results, Rx reminders. |
| **Language Prefs** | `/settings/language` | `language_preferences_screen.dart` | UI language selection (English, Hindi, Telugu, Tamil, Marathi) & Voice intake dialect. |
| **Privacy & Consent** | `/settings/privacy` | `privacy_consent_screen.dart` | ABDM consent manager, encryption technical disclosures, data download, audit access logs. |
| **Help & Support** | `/settings/help` | `help_support_screen.dart` | National health emergency speed dials (108, 102, 1075), FAQs, issue report ticket form. |
| **Doctor Profile** | `/doctor/profile` | `doctor_profile_screen.dart` | Dr. Rajesh Sharma credentials, NMC registration, hospital affiliation, consultation schedule. |
| **Doctor Account** | `/doctor/settings` | `doctor_account_settings_screen.dart`| Clinic affiliation, OPD room assignment, digital signature key status. |
| **Doctor Consultation**| `/doctor/consultation-preferences` | `doctor_consultation_preferences_screen.dart` | Consultation slot pacing (10, 15, 20 min), auto-expand SOAP toggles, triage prioritization. |
| **Doctor Notifications**| `/doctor/notifications` | `doctor_notifications_screen.dart` | Critical panic lab alert switches, emergency arrivals, OPD queue announcements. |
| **Doctor Help** | `/doctor/help` | `doctor_help_support_screen.dart` | Optical QR scanner troubleshooting, digital signature guidelines, dedicated IT hotline. |

---

## 3. Mock Data & In-Memory Providers Requiring Replacement

| Provider / Model | Current Mock Implementation | Target Backend Data Source | Replacement Strategy |
|---|---|---|---|
| `authProvider` (`AuthNotifier`) | Hardcoded OTP (`918957`), artificial `Future.delayed(600ms)`, in-memory `AuthState` without JWT tokens. | Supabase Auth API (`POST /auth/v1/otp`, `POST /auth/v1/verify`) + MediAssist backend token verification. | Inject `AuthRepository` backed by Supabase Auth and secure storage. Store `access_token` and `refresh_token`. |
| `doctorPortalScreen` | Direct bypass into `/doctor-dashboard` with hardcoded license `MCI-88421-DEL`. | Supabase Auth clinician login + `GET /api/v1/doctor/profile` & `GET /api/v1/doctor/verification-status`. | Validate doctor credentials; enforce `verification_status == 'verified'` before permitting clinical queue access. |
| `voiceIntakeProvider` (`VoiceIntakeNotifier`) | Simulated 200ms `Timer.periodic`, randomized amplitudes (`0.2 + rand*0.75`), assigns mock filename string `intake_patient_hamza_001.m4a`. | Device audio recording (`record` package) -> `POST /api/v1/patient/voice-recordings` (`multipart/form-data` to `"voice-recordings"` bucket). | Capture real mono WAV/AAC audio from microphone, upload actual bytes to backend, receive real `recording_id`. |
| `aiScribeProcessingScreen` | Static sequential `Future.delayed` timer (1500ms per stage) auto-navigating to `/clinical-report`. | `GET /api/v1/patient/voice-recordings/{id}` (polling for Whisper STT) -> `POST /api/v1/patient/voice-recordings/{id}/extract-history` -> `POST /api/v1/patient/clinical-summary/generate`. | Replace timer with active backend job status polling until `transcription_status == 'completed'`. |
| `clinicalReportProvider` (`ClinicalReportNotifier`) | Pre-defined hardcoded sample factories (`sampleHamzali`, `sampleTavish`, `sampleRonaldo`) in `ClinicalReportModel`. | `GET /api/v1/patient/clinical-summary/{id}` + `GET /api/v1/patient/clinical-extractions/{id}`. | Bind UI to real backend clinical extraction drafts and clinical summary responses. Support patient confirmation (`POST .../confirm`). |
| `medicalRecordsProvider` (`MedicalRecordsNotifier`) | Static in-memory lists `_initialVisits`, `_initialLabReports`, `_initialPrescriptions`, and local document draft object. | `GET /api/v1/patient/documents`, `GET /api/v1/patient/medical-history`, and doctor shared records endpoints. | Replace with remote repositories. Documents are retrieved from `medical-documents` bucket; history from `medical-history`. |
| `DoctorShareSession` | Local in-memory session with custom string `mediassist://session/$sessionId?pin=$accessPin&token=$tokenNumber`. | `POST /api/v1/patient/shares` (returns `{id, qr_token, expires_at, has_pin}`). | Backend generates the cryptographically secure `qr_token` (SHA-256 hashed in database). Flutter app renders this raw token in `qr_flutter`. |
| `doctorQrScannerScreen` | Simulated camera viewfinder with manual button callback and PIN dialog. | `POST /api/v1/doctor/shares/redeem` (sends `{qr_token, pin}`) -> `GET /api/v1/doctor/shared-records/{share_id}`. | Mobile camera scanner scans plaintext `qr_token`, posts to backend redeem endpoint, receives decrypted clinical records. |
| `profileProvider` (`ProfileNotifier`) | Hardcoded `_defaultPatient` (Hamzali Khan, ABHA `91-8842-1920-4921`) and `_defaultDoctor` (Dr. Rajesh Sharma, MD). | `GET /api/v1/patient/profile`, `PATCH /api/v1/patient/profile`, `GET /api/v1/doctor/profile`, `PATCH /api/v1/doctor/profile`. | Fetch patient/doctor demographic profiles dynamically from backend database upon login. |

---

## 4. Hardware, Networking & Native Package Status

An inspection of `pubspec.yaml` reveals that the project currently possesses only foundational UI dependencies (`flutter_riverpod: ^3.5.0`, `go_router: ^18.1.3`, `google_fonts: ^9.0.0`, `intl: ^0.20.3`, `qr_flutter: ^4.1.0`). 

To bridge the frontend with live hardware and backend microservices, the following package capabilities must be incorporated in subsequent phases:

| Capability | Current Status | Required Package Recommendation | Justification & Architectural Role |
|---|---|---|---|
| **HTTP / REST Client** | ❌ **Missing** (0 packages) | `dio: ^5.7.0` (or `http: ^1.2.2`) | Required for REST calls, multipart streaming, bearer token interceptors, request correlation (`X-Request-ID`), and standardized error response deserialization. |
| **Secure Token Storage** | ❌ **Missing** (0 packages) | `flutter_secure_storage: ^9.2.2` | Stores Supabase JWT access and refresh tokens in Android Keystore / iOS Keychain. Prevents plain-text token leakage. |
| **Local Key-Value Cache** | ❌ **Missing** (0 packages) | `shared_preferences: ^2.3.3` | Persists non-sensitive user preferences (UI language, theme, biometric switch state, onboarding flags). |
| **Supabase Client SDK** | ❌ **Missing** (0 packages) | `supabase_flutter: ^2.8.0` | Provides native phone OTP authentication, automatic session refresh, and signed URL generation for private buckets. |
| **Microphone Audio Recording**| ❌ **Missing** (Simulated) | `record: ^5.2.0` | Accesses Android/iOS audio hardware, streams amplitude data for waveform visualization, and produces standard 16kHz mono WAV / AAC files. |
| **Audio File Playback** | ❌ **Missing** (Simulated) | `audioplayers: ^6.1.0` | Local audio playback control for patient to review captured voice intake before submission. |
| **File & Document Picker** | ❌ **Missing** (Simulated) | `file_picker: ^8.1.7` & `image_picker: ^1.1.2` | Allows patient to select medical documents (PDFs, prescription photos, lab scans) from device storage or camera. |
| **Camera & QR Scanning** | ❌ **Missing** (Simulated) | `mobile_scanner: ^6.0.4` | Accesses camera hardware on doctor terminal to scan patient QR codes with high-speed barcode recognition. |
| **Runtime Permissions** | ❌ **Missing** (0 packages) | `permission_handler: ^11.3.1` | Manages runtime permission requests for Microphone (`RECORD_AUDIO`) and Camera (`CAMERA`) with proper fallback dialogs. |

---

## 5. Feature-to-Backend Endpoint Mapping

This mapping adheres strictly to the **MediAssist API Contract** cataloged in `docs/ANDROID_BACKEND_INTEGRATION_GUIDE.md` and the FastAPI OpenAPI schema.

### 5.1 System Health & Diagnostics
| Flutter Feature / Route | HTTP Operation | Backend Endpoint | Request Body / Params | Expected Response Model |
|---|---|---|---|---|
| App Startup / Health Guard | `GET` | `/` | None | Root service discovery metadata (`name`, `version`, `api_v1`) |
| Network Probe (Lightweight)| `GET` | `/health` | None | `HealthCheckResponse`: `status="healthy"`, `timestamp` |
| Comprehensive System Probe | `GET` | `/api/v1/health` | None | Detailed health status including database connectivity |

### 5.2 Authentication & Session Flow
| Flutter Feature / Route | HTTP Operation | Backend Endpoint | Request Body / Params | Expected Response Model |
|---|---|---|---|---|
| Phone Sign In / Sign Up (`/phone-auth`) | `POST` | Supabase Auth `/auth/v1/otp` | `{"phone": "+91XXXXXXXXXX"}` | `{"message_id": "...", "status": "sent"}` |
| OTP Verification (`/otp-verification`) | `POST` | Supabase Auth `/auth/v1/verify` | `{"phone": "...", "token": "XXXXXX", "type": "sms"}` | Returns `access_token` (JWT ES256/HS256) + `refresh_token` + `user` |
| Doctor Sign In (`/doctor-portal`) | `POST` | Supabase Auth `/auth/v1/token?grant_type=password` | `{"email": "...", "password": "..."}` | Returns doctor `access_token` |

### 5.3 Patient Profile & Demographics
| Flutter Feature / Route | HTTP Operation | Backend Endpoint | Request Body / Params | Expected Response Model |
|---|---|---|---|---|
| Dashboard Header & Profile (`/patient-dashboard`, `/patient/profile`) | `GET` | `/api/v1/patient/profile` | None (Bearer token in header) | `PatientProfileResponse`: `id`, `user_id`, `full_name`, `date_of_birth`, `gender`, `blood_group`, `emergency_contact_phone`, `address`, `height_cm`, `weight_kg` |
| Edit Personal Info (`/patient/edit-profile`) | `PATCH` | `/api/v1/patient/profile` | `PatientProfileUpdate`: all demographic fields optional | Updated `PatientProfileResponse` |

### 5.4 Patient Medical History
| Flutter Feature / Route | HTTP Operation | Backend Endpoint | Request Body / Params | Expected Response Model |
|---|---|---|---|---|
| Profile Vitals & Records Dashboard (`/records`, `/patient/profile`) | `GET` | `/api/v1/patient/medical-history` | None | `List[PatientMedicalHistoryResponse]`: `id`, `category`, `title`, `description`, `diagnosed_date`, `is_active`, `metadata` |
| Add Medical Entry | `PUT` | `/api/v1/patient/medical-history` | `PatientMedicalHistoryCreate`: `category` (`chronic_condition`, `current_medication`, `allergy`, etc.), `title`, `description` | `PatientMedicalHistoryResponse` |
| Update / Deactivate Entry | `PATCH` | `/api/v1/patient/medical-history` | `PatientMedicalHistoryUpdate`: `entry_id`, `is_active=false` | Updated entry |

### 5.5 Medical Document Upload & Vault
| Flutter Feature / Route | HTTP Operation | Backend Endpoint | Request Body / Params | Expected Response Model |
|---|---|---|---|---|
| Upload Screen (`/records/upload`, `/records/preview`) | `POST` | `/api/v1/patient/documents` | `multipart/form-data`: `file` (PDF/JPEG/PNG <= 10MB), `document_type`, `title`, `notes` | `DocumentResponse`: `id`, `file_name`, `file_size_bytes`, `storage_path`, `document_type`, `created_at` |
| Records Dashboard (`/records`) | `GET` | `/api/v1/patient/documents` | Query: `limit`, `offset` | `DocumentListResponse`: `total_count`, `items: List[DocumentResponse]` |
| Document Preview (`/records/preview`) | `GET` | `/api/v1/patient/documents/{document_id}` | Path: `document_id` | `DocumentResponse` |
| View / Download Attachment | `GET` | `/api/v1/patient/documents/{document_id}/download` | Path: `document_id` | `{"download_url": "https://...signed_url..."}` (Time-bounded 15m) |
| Delete Document | `DELETE` | `/api/v1/patient/documents/{document_id}` | Path: `document_id` | `204 No Content` |

### 5.6 Voice Intake, Transcription & AI Medical Scribe
| Flutter Feature / Route | HTTP Operation | Backend Endpoint | Request Body / Params | Expected Response Model |
|---|---|---|---|---|
| Voice Intake Sheet (`clinical_voice_intake_sheet.dart`) | `POST` | `/api/v1/patient/voice-recordings` | `multipart/form-data`: `audio_file` (WAV/AAC <= 25MB), `duration_seconds` | `VoiceRecordingResponse`: `id`, `storage_path`, `transcription_status="pending"`, `created_at` |
| AI Scribe Stage 1 & 2 (`/ai-scribe`) | `GET` | `/api/v1/patient/voice-recordings/{recording_id}` | Path: `recording_id` | Polls until `transcription_status == "completed"` (or `"failed"`) |
| Spoken Transcript Fetch | `GET` | `/api/v1/patient/voice-recordings/{recording_id}/transcript` | Path: `recording_id` | `TranscriptResponse`: `transcript_text`, `confidence_score`, `language` |
| Retry Failed Transcription | `POST` | `/api/v1/patient/voice-recordings/{recording_id}/retry` | Path: `recording_id` | `VoiceRecordingResponse`: status reset to `"pending"` |
| AI Scribe Stage 3 (`/ai-scribe`) | `POST` | `/api/v1/patient/voice-recordings/{recording_id}/extract-history` | Optional `ClinicalExtractionRequest` | `ClinicalExtractionResponse`: `id`, `recording_id`, `status="extracted"`, `items: List[ExtractedItem]` |
| Extraction Draft Review | `GET` | `/api/v1/patient/clinical-extractions/{extraction_id}` | Path: `extraction_id` | `ClinicalExtractionResponse` |
| Confirm Extracted Items | `POST` | `/api/v1/patient/clinical-extractions/{extraction_id}/confirm` | None | `200 OK`: Staged items committed to `patient_medical_history` |

### 5.7 AI Clinical Summary & Doctor-Ready Report
| Flutter Feature / Route | HTTP Operation | Backend Endpoint | Request Body / Params | Expected Response Model |
|---|---|---|---|---|
| Generate Summary CTA | `POST` | `/api/v1/patient/clinical-summary/generate` | Optional `ClinicalSummaryGenerateRequest` | `ClinicalSummaryResponse`: `id`, `summary_text`, `chief_complaints`, `provisional_assessment`, `plan` |
| Clinical Report Screen (`/clinical-report`) | `GET` | `/api/v1/patient/clinical-summary/{summary_id}` | Path: `summary_id` | `ClinicalSummaryResponse` with full SOAP sections |
| Patient Edit Draft Summary | `PATCH` | `/api/v1/patient/clinical-summary/{summary_id}` | `ClinicalSummaryUpdate`: revised fields | Updated `ClinicalSummaryResponse` |
| Finalize Summary Confirmation | `POST` | `/api/v1/patient/clinical-summary/{summary_id}/confirm` | None | `200 OK`: summary marked confirmed and ready for QR share |

### 5.8 Consent-Based QR Sharing (Patient Journey)
| Flutter Feature / Route | HTTP Operation | Backend Endpoint | Request Body / Params | Expected Response Model |
|---|---|---|---|---|
| Generate QR Code (`/records/doctor-qr`, `/records/configure-share`) | `POST` | `/api/v1/patient/shares` | `PatientShareCreateRequest`: `{"doctor_id": null, "share_scope": ["soap", "visits", "labs", "prescriptions"], "pin": "AV-4892"}` | `PatientShareCreateResponse`: `id`, `qr_token` (plaintext single-use token), `expires_at` (15-min TTL), `has_pin: true` |
| Share Access Audit Screen (`/records/access-status`) | `GET` | `/api/v1/patient/shares` | Query: `status` filter | `List[PatientShareListResponse]`: `id`, `status` (`active`, `redeemed`, `expired`, `revoked`), `created_at`, `expires_at` |
| Share Detail | `GET` | `/api/v1/patient/shares/{share_id}` | Path: `share_id` | `PatientShareDetailResponse` (Token and hash are never exposed) |
| Instant Revoke CTA (`/records/access-status`) | `POST` | `/api/v1/patient/shares/{share_id}/revoke` | Path: `share_id` | `200 OK`: `{"status": "revoked"}`. Doctor access immediately terminated. |

### 5.9 Doctor QR Scanner & Shared Records (Doctor Journey)
| Flutter Feature / Route | HTTP Operation | Backend Endpoint | Request Body / Params | Expected Response Model |
|---|---|---|---|---|
| Optical QR Scan / Manual PIN (`/doctor/scan-qr`) | `POST` | `/api/v1/doctor/shares/redeem` | `DoctorShareRedeemRequest`: `{"qr_token": "<scanned_token>", "pin": "AV-4892"}` | `DoctorShareRedeemResponse`: `share_id`, `session_valid_until` (+24h), `share_scope` |
| Doctor Queue / Active Shares (`/doctor-dashboard`) | `GET` | `/api/v1/doctor/shared-records` | None | `List[DoctorSharedRecordSummary]`: active patient consultation passes |
| Decrypted Patient Summary Sheet | `GET` | `/api/v1/doctor/shared-records/{share_id}` | Path: `share_id` | `DoctorDecryptedPatientRecord`: patient profile, confirmed medical history, clinical summary narrative, documents |
| Doctor Profile & Verification (`/doctor/profile`) | `GET` | `/api/v1/doctor/profile` | None | `DoctorProfileResponse`: license, hospital, verification status |
| Doctor NMCN Status Check | `GET` | `/api/v1/doctor/verification-status` | None | `DoctorVerificationResponse`: `status="verified"` |

---

## 6. Discrepancies & Incompatibilities Identified

1. **QR Token Payload Structure**:
   - *Existing Frontend:* Formats QR data as a custom deep link: `mediassist://session/$sessionId?pin=$accessPin&token=$tokenNumber`.
   - *Backend Contract:* The backend generates a high-entropy cryptographically random `qr_token` (stored only as a SHA-256 hash in the database). The QR code on the patient screen **must encode only the plaintext `qr_token`**. The PIN is entered separately by the doctor or passed as a companion parameter. The deep-link format is incompatible with the backend validator.
2. **Clinical Scribe Asynchronous Architecture**:
   - *Existing Frontend:* Operates synchronously using UI timers (`Future.delayed`) assuming speech-to-text and structuring are instantaneous.
   - *Backend Contract:* Audio transcription (Faster-Whisper) and extraction (LLM) run asynchronously. The client must handle intermediate states (`pending`, `processing`, `completed`, `failed`) and poll the backend or await results.
3. **Clinical Scribe vs Summary Model Separation**:
   - *Existing Frontend:* Treats `ClinicalReportModel` as a monolithic entity containing both extracted tags (Allergies, Medications) and summary narrative.
   - *Backend Contract:* Explicitly bifurcates this into:
     - **Clinical History Extraction** (`/api/v1/patient/clinical-extractions`): discrete symptoms, medications, and allergies that stage directly into the patient's longitudinal health record.
     - **Clinical Consultation Summary** (`/api/v1/patient/clinical-summary`): structured SOAP narrative document for doctor consultation.
4. **Document Metadata & File Types**:
   - *Existing Frontend:* Stores `fileSize` as formatted strings (`'2.4 MB'`) and arbitrary tag arrays (`['#UploadedRecord']`).
   - *Backend Contract:* Enforces strict integer bytes (`file_size_bytes <= 10485760`) and strict MIME type validation (`application/pdf`, `image/jpeg`, `image/png`).

---

## 7. Network Configuration & Device Connectivity Plan

### 7.1 Development Base URL Resolution Strategy
To avoid brittle hardcoding of local IP addresses, base URLs should be loaded dynamically via Dart environment definitions (`String.fromEnvironment('API_BASE_URL')`):

```dart
class ApiConfig {
  static const String _defaultEmulatorUrl = 'http://10.0.2.2:8000';
  static const String _defaultIosSimUrl = 'http://127.0.0.1:8000';
  
  static String get baseUrl {
    const customUrl = String.fromEnvironment('API_BASE_URL');
    if (customUrl.isNotEmpty) return customUrl;
    
    if (kIsWeb) return 'http://localhost:8000';
    if (Platform.isAndroid) return _defaultEmulatorUrl;
    return _defaultIosSimUrl;
  }
}
```

### 7.2 Connectivity Matrix

| Device / Execution Context | Host Address | Full Base URL | Configuration Requirements |
|---|---|---|---|
| **Android Official Emulator** | `10.0.2.2:8000` | `http://10.0.2.2:8000` | `10.0.2.2` automatically routes to host PC `127.0.0.1`. Cleartext HTTP enabled in manifest. |
| **Physical Android Phone (Local LAN)** | `<PC_LAN_IP>:8000` | `http://192.168.X.X:8000` | Phone and PC on same Wi-Fi. FastAPI bound to `0.0.0.0`. PC firewall port 8000 opened. Pass via `--dart-define=API_BASE_URL=http://<PC_LAN_IP>:8000`. |
| **Physical Phone (Remote / Cellular)** | `<tunnel_host>` | `https://xxxx.ngrok-free.app` | Secure tunnel (ngrok / cloudflared). No cleartext configuration needed as traffic is TLS-terminated. |
| **Staging / Production Server** | `<production_domain>`| `https://api.mediassist.app` | Mandatory HTTPS. Cleartext disabled. |

### 7.3 Android Cleartext Network Security Configuration
Modern Android (API 28+) denies non-HTTPS traffic by default. For local development targeting `10.0.2.2` or LAN IPs without TLS:

1. Create `android/app/src/main/res/xml/network_security_config.xml`:
   ```xml
   <?xml version="1.0" encoding="utf-8"?>
   <network-security-config>
       <domain-config cleartextTrafficPermitted="true">
           <domain includeSubdomains="true">10.0.2.2</domain>
           <domain includeSubdomains="true">127.0.0.1</domain>
           <domain includeSubdomains="true">localhost</domain>
           <!-- Allow LAN subnet for physical phone testing -->
           <domain includeSubdomains="true">192.168.0.0/16</domain>
           <domain includeSubdomains="true">192.168.1.0/24</domain>
       </domain-config>
   </network-security-config>
   ```
2. Reference the config in `android/app/src/main/AndroidManifest.xml`:
   ```xml
   <application
       android:networkSecurityConfig="@xml/network_security_config"
       ... >
   ```
3. **Production Hardening Requirement**: In production release builds (`android/app/src/main/res/xml/network_security_config.xml` or flavor-specific configurations), cleartext must be disabled (`cleartextTrafficPermitted="false"`), mandating trusted CA-signed certificates.

---

## 8. Authentication & Token Lifecycle Plan

```mermaid
sequenceDiagram
    autonumber
    actor Patient as Flutter Client
    participant Supabase as Supabase Auth
    participant Keystore as flutter_secure_storage
    participant Backend as FastAPI Backend

    Patient->>Supabase: signInWithOtp(phone: "+919876543210")
    Supabase-->>Patient: 200 OTP Sent
    Patient->>Supabase: verifyOtp(phone, token: "918957")
    Supabase-->>Patient: 200 OK (access_token ES256, refresh_token)

    Patient->>Keystore: Store access_token & refresh_token securely
    
    Patient->>Backend: GET /api/v1/patient/profile<br/>Header: Authorization: Bearer <access_token>
    Note over Backend: Validates JWT via Supabase JWKS.<br/>Resolves public.users & patient_profiles.<br/>Verifies role == 'patient'.
    Backend-->>Patient: 200 OK (PatientProfileResponse)

    alt Token Expired (401 TOKEN_EXPIRED)
        Backend-->>Patient: 401 Unauthorized (TOKEN_EXPIRED)
        Patient->>Supabase: refreshSession(refresh_token)
        Supabase-->>Patient: New access_token
        Patient->>Keystore: Update access_token
        Patient->>Backend: Retry failed request with new access_token
    end
```

### Key Security Safeguards
1. **Zero Secret Exposure**: The Flutter application contains zero database passwords or JWT signing secrets. It holds only the public `SUPABASE_ANON_KEY` and client endpoint URLs.
2. **Ephemeral QR Token**: The `qr_token` received during share creation is held strictly in transient Riverpod memory and is never committed to persistent storage.
3. **Role Gating**: Patient tokens submitting requests to `/api/v1/doctor/*` or unverified doctors submitting requests to `/api/v1/doctor/shares/redeem` are rejected with HTTP 403 `DOCTOR_NOT_VERIFIED` by backend policy.

---

## 9. Risks, Dependencies & Blockers

| Risk / Dependency | Impact | Mitigation Strategy |
|---|---|---|
| **Android 14+ Audio & Camera Runtime Permissions** | High | Incorporate `permission_handler` with graceful UI permission rationale banners and settings redirection if denied. |
| **Large Audio File Uploads on Weak 3G/4G** | Medium | Limit audio capture to 16kHz mono WAV / 128kbps AAC. Enforce client-side size checking (< 25MB) prior to multipart dispatch. |
| **JWKS Network Latency in Development** | Low | Backend supports offline `HS256` test tokens in development mode (`SUPABASE_JWT_SECRET`) if live internet is unavailable. |
| **Android Cleartext Rejection on Physical Phone** | High | Provide clear `network_security_config.xml` rules and verify developer machines bind Uvicorn to `0.0.0.0`. |
| **Offline Consultation Scenarios** | Medium | Maintain the existing in-memory Riverpod mock state as an offline fallback/cache when backend connectivity fails. |

---

## 10. Ordered Implementation Sequence for Next Phase

1. **Step 1: Network & Security Foundation**
   - Add dependencies to `pubspec.yaml`: `dio`, `flutter_secure_storage`, `shared_preferences`.
   - Add `android.permission.INTERNET` to `AndroidManifest.xml`.
   - Add `network_security_config.xml` for local emulator and LAN IP debugging.
   - Implement `ApiClient` with Dio interceptors for `Authorization: Bearer <token>`, `X-Request-ID`, and `AppException` error parsing.

2. **Step 2: Authentication & Token Storage Integration**
   - Implement `TokenStorageService` using `flutter_secure_storage`.
   - Replace in-memory `AuthNotifier` with live Supabase Auth / Backend authentication repository.
   - Connect `PhoneAuthScreen` and `OtpVerificationScreen` to live OTP dispatch and verification.

3. **Step 3: Patient Profile & Medical History Integration**
   - Bind `PatientProfileScreen` and `EditPersonalInfoScreen` to `GET/PATCH /api/v1/patient/profile`.
   - Bind Medical Records categories to `GET/PUT /api/v1/patient/medical-history`.

4. **Step 4: Real Audio Recording & Whisper AI Scribe Integration**
   - Add `record` and `audioplayers` dependencies.
   - Request microphone runtime permission in `ClinicalVoiceIntakeSheet`.
   - Stream audio capture to disk, upload to `POST /api/v1/patient/voice-recordings`.
   - Update `AiScribeProcessingScreen` to poll `/api/v1/patient/voice-recordings/{id}` until transcription completes.
   - Trigger `POST /extract-history` and bind results to `ClinicalReportScreen`.

5. **Step 5: Medical Document Upload Pipeline**
   - Add `file_picker` and `image_picker`.
   - Wire `MedicalDocumentUploadScreen` to `POST /api/v1/patient/documents` (`multipart/form-data`).
   - Wire preview and signed download URL to `GET /api/v1/patient/documents/{id}/download`.

6. **Step 6: Consent-Based QR Sharing & Optical Scanning**
   - Update `DoctorQrScreen` to call `POST /api/v1/patient/shares` and display the genuine `qr_token` in `qr_flutter`.
   - Add `mobile_scanner` to doctor portal.
   - Connect `DoctorQrScannerScreen` to `POST /api/v1/doctor/shares/redeem` and fetch decrypted records via `GET /api/v1/doctor/shared-records/{id}`.
   - Wire instant revocation in `ShareAccessStatusScreen` to `POST /api/v1/patient/shares/{id}/revoke`.

---

## 11. Verification & Baseline Audit Results

```text
================================================================================
STATIC CODE ANALYSIS:
$ flutter analyze
Analyzing AROGYAVANI MAIN...
No issues found! (ran in 111.1s)
================================================================================
AUTOMATED TEST SUITE:
$ flutter test
00:00 +0: loading test/core_widgets_test.dart
...
00:05 +48: All tests passed!
================================================================================
GIT STATUS:
On branch main
Your branch is up to date with 'origin/main'.
Untracked files:
  docs/FLUTTER_BACKEND_INTEGRATION_AUDIT.md
================================================================================
```
*(All 48 existing tests pass with 0 failures, and the Flutter analyzer reports 0 issues).*
