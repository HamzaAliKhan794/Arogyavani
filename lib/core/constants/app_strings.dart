/// Application-wide string constants for MediAssist
class AppStrings {
  AppStrings._();

  // Branding
  static const String appName = 'MediAssist';
  static const String appTagline = 'Your health story, ready for the doctor.';
  static const String securityNotice = 'Encrypted, HIPAA & ABHA compliant healthcare platform';
  static const String privacyNotice = '🔒 End-to-end encrypted clinical platform · Privacy safeguarded';

  // Role Selection
  static const String continueAs = 'Continue as';
  static const String selectPortal = 'Select your portal to get started';
  static const String imPatient = "I'm a Patient";
  static const String patientDesc = 'Access your medical records, check in, and share health history with your doctor';
  static const String imDoctor = "I'm a Doctor";
  static const String doctorDesc = 'Review patient summaries, visit queues, and manage clinical consultations';

  // Patient Portal
  static const String changeRole = 'Change Role';
  static const String patientPortal = 'PATIENT PORTAL';
  static const String patientAccount = 'Patient Account';
  static const String patientAccountSubtitle = 'Choose whether to sign in or create your profile';
  static const String signIn = 'Sign In';
  static const String signInDesc = 'Already have an account? Sign in quickly with your phone number and OTP';
  static const String createAccount = 'Create New Account';
  static const String createAccountDesc = 'First time visiting? Register your mobile number to start your clinical record';

  // Auth Mobile
  static const String signInWithMobile = 'Sign In with Mobile';
  static const String enterMobileNumber = 'Enter your registered mobile number';
  static const String devModeWarning = 'Development Mode: Live SMS is not connected yet. Your test OTP will be displayed directly on the next screen.';
  static const String mobileNumberLabel = 'Mobile Number';
  static const String getVerificationCode = 'Get Verification Code';
  static const String newToArogyavani = 'New to MediAssist?';
  static const String newToMediAssist = newToArogyavani;
  static const String createAnAccount = 'Create an account';

  // Auth OTP
  static const String verifyCode = 'Verify Code';
  static const String devModeTestOtp = 'DEVELOPMENT MODE TEST OTP';
  static const String clickToAutoFill = 'Click the code above to auto-fill';
  static const String enter6DigitOtp = 'Enter 6-Digit OTP';
  static const String verifyAndContinue = 'Verify & Continue';
  static const String backToMobile = '← Back to Mobile';
  static const String resendCode = 'Resend Code';

  // Dashboard
  static const String aiClinicalIntakeHub = 'AI Clinical Intake & Consultation Hub';
  static const String opdLive = 'OPD Live';
  static const String abhaReady = 'ABHA Ready';
  static const String talkToArogyavani = 'Talk to MediAssist';
  static const String talkToMediAssist = talkToArogyavani;
  static const String intakeHeroDesc = 'Speak symptoms naturally — clinical AI formats doctor-ready SOAP notes before your turn.';
  static const String startClinicalIntake = 'Start Clinical Intake';
  static const String languageSupport = '✓ Hindi, English & Regional';
  static const String summaryGrade = '✓ Physician-grade summary';

  // Quick Access
  static const String quickAccess = 'QUICK ACCESS';
  static const String opdVisits = 'OPD Visits';
  static const String labReports = 'Lab Reports';
  static const String rxRecords = 'Rx Records';
  static const String doctorQr = 'Doctor QR';

  // Workflow
  static const String clinicalWorkflow = 'CLINICAL WORKFLOW';
  static const String stepSymptoms = 'Symptoms';
  static const String stepReports = 'Reports';
  static const String stepSummary = 'Summary';
  static const String stepDoctor = 'Doctor';
}
