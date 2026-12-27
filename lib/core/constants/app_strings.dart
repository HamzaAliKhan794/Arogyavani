import 'app_localizations.dart';

/// Application-wide localized string getters for MediAssist.
/// Brand name 'MediAssist' stays unchanged across all languages.
class AppStrings {
  AppStrings._();

  // Branding
  static const String appName = 'MediAssist';
  static String get appTagline => tr('Your health story, ready for the doctor.');
  static String get securityNotice => tr('Encrypted, HIPAA & ABHA compliant healthcare platform');
  static String get privacyNotice => tr('🔒 End-to-end encrypted clinical platform · Privacy safeguarded');

  // Role Selection
  static String get continueAs => tr('Continue as');
  static String get selectPortal => tr('Select your portal to get started');
  static String get imPatient => tr("I'm a Patient");
  static String get patientDesc => tr('Access your medical records, check in, and share health history with your doctor');
  static String get imDoctor => tr("I'm a Doctor");
  static String get doctorDesc => tr('Review patient summaries, visit queues, and manage clinical consultations');

  // Patient Portal
  static String get changeRole => tr('Change Role');
  static String get patientPortal => tr('PATIENT PORTAL');
  static String get patientAccount => tr('Patient Account');
  static String get patientAccountSubtitle => tr('Choose whether to sign in or create your profile');
  static String get signIn => tr('Sign In');
  static String get signInDesc => tr('Already have an account? Sign in quickly with your phone number and OTP');
  static String get createAccount => tr('Create New Account');
  static String get createAccountDesc => tr('First time visiting? Register your mobile number to start your clinical record');

  // Auth Mobile
  static String get signInWithMobile => tr('Sign In with Mobile');
  static String get enterMobileNumber => tr('Enter your registered mobile number');
  static String get devModeWarning => tr('Live SMS is not connected yet. Your test OTP will be displayed directly on the next screen.');
  static String get mobileNumberLabel => tr('Mobile Number');
  static String get getVerificationCode => tr('Get Verification Code');
  static String get newToArogyavani => tr('New to MediAssist?');
  static String get newToMediAssist => newToArogyavani;
  static String get createAnAccount => tr('Create an account');

  // Auth OTP
  static String get verifyCode => tr('Verify Code');
  static String get devModeTestOtp => tr('DEVELOPMENT MODE TEST OTP');
  static String get clickToAutoFill => tr('Click the code above to auto-fill');
  static String get enter6DigitOtp => tr('Enter 6-Digit OTP');
  static String get verifyAndContinue => tr('Verify & Continue');
  static String get backToMobile => tr('← Back to Mobile');
  static String get resendCode => tr('Resend Code');

  // Dashboard
  static String get aiClinicalIntakeHub => tr('AI Clinical Intake & Consultation Hub');
  static String get opdLive => tr('OPD Live');
  static String get abhaReady => tr('ABHA Ready');
  static String get talkToArogyavani => tr('Talk to MediAssist');
  static String get talkToMediAssist => talkToArogyavani;
  static String get intakeHeroDesc => tr('Speak symptoms naturally — clinical AI formats doctor-ready SOAP notes before your turn.');
  static String get startClinicalIntake => tr('Start Clinical Intake');
  static String get languageSupport => tr('Hindi, English & Regional');
  static String get summaryGrade => tr('Physician-grade summary');

  // Quick Access
  static String get quickAccess => tr('QUICK ACCESS');
  static String get opdVisits => tr('OPD Visits');
  static String get labReports => tr('Lab Reports');
  static String get rxRecords => tr('Rx Records');
  static String get doctorQr => tr('Doctor QR');

  // Workflow
  static String get clinicalWorkflow => tr('CLINICAL WORKFLOW');
  static String get stepSymptoms => tr('Symptoms');
  static String get stepReports => tr('Reports');
  static String get stepSummary => tr('Summary');
  static String get stepDoctor => tr('Doctor');
}
