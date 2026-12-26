/// Runtime localization helper supporting English and Hindi across core screens.
class AppLocalizations {
  final String language;

  const AppLocalizations([this.language = 'English']);

  bool get isHindi => language.toLowerCase().contains('hindi') || language == 'hi';

  // Dashboard
  String get quickAccess => isHindi ? 'त्वरित पहुँच' : 'QUICK ACCESS';
  String get opdVisits => isHindi ? 'OPD विज़िट' : 'OPD Visits';
  String get labReports => isHindi ? 'लैब रिपोर्ट' : 'Lab Reports';
  String get rxRecords => isHindi ? 'पर्चे (Rx)' : 'Rx Records';
  String get doctorQr => isHindi ? 'डॉक्टर QR' : 'Doctor QR';

  String get startClinicalIntake => isHindi ? 'क्लिनिकल इनटेक शुरू करें' : 'Start Clinical Intake';
  String get talkToMediAssist => isHindi ? 'MediAssist से बात करें' : 'Talk to MediAssist';
  String get intakeHeroDesc => isHindi
      ? 'अपने लक्षण बोलें — AI डॉक्टर के लिए तैयार SOAP नोट्स बनाएगा।'
      : 'Speak symptoms naturally — clinical AI formats doctor-ready SOAP notes before your turn.';
  String get languageSupport => isHindi ? 'हिन्दी, अंग्रेज़ी और क्षेत्रीय' : 'Hindi, English & Regional';
  String get summaryGrade => isHindi ? 'डॉक्टर-स्तरीय सारांश' : 'Physician-grade summary';
  String get aiClinicalIntakeHub => isHindi
      ? 'AI क्लिनिकल इनटेक और परामर्श केंद्र'
      : 'AI Clinical Intake & Consultation Hub';

  String get clinicalWorkflow => isHindi ? 'क्लिनिकल प्रक्रिया' : 'CLINICAL WORKFLOW';
  String get stepSymptoms => isHindi ? 'लक्षण' : 'Symptoms';
  String get stepReports => isHindi ? 'रिपोर्ट' : 'Reports';
  String get stepSummary => isHindi ? 'सारांश' : 'Summary';
  String get stepDoctor => isHindi ? 'डॉक्टर' : 'Doctor';

  String get exploreTitle => isHindi ? 'MediAssist एक्सप्लोर करें' : 'Explore MediAssist';
  String get exploreSubtitle => isHindi ? 'अस्पताल और डिजिटल स्वास्थ्य सेवाएँ' : 'Hospital & digital health services';

  String get navHome => isHindi ? 'होम' : 'Home';
  String get navOpdQueue => isHindi ? 'OPD कतार' : 'OPD Queue';
  String get navRecords => isHindi ? 'रिकॉर्ड' : 'Records';
  String get navAccount => isHindi ? 'खाता' : 'Account';

  // Voice Intake Sheet
  String get voiceIntakeTitle => isHindi ? 'क्लिनिकल वॉइस इनटेक' : 'Clinical Voice Intake';
  String get voiceIntakeSubtitle => isHindi
      ? 'हिन्दी, अंग्रेज़ी या क्षेत्रीय भाषा में बोलें'
      : 'Speak naturally in Hindi, English, or Regional';
  String get generateReport => isHindi ? 'डॉक्टर-रेडी रिपोर्ट बनाएँ' : 'Generate Doctor-Ready Report';

  String greetingFor(String defaultGreeting) {
    if (!isHindi) return defaultGreeting;
    final lower = defaultGreeting.toLowerCase();
    if (lower.contains('morning')) return 'सुप्रभात';
    if (lower.contains('afternoon')) return 'शुभ दोपहर';
    if (lower.contains('evening')) return 'शुभ संध्या';
    return 'नमस्ते';
  }
}
