import 'app_translations_map.dart';

/// Global runtime translator backed by the 9-Indian-language static dictionary.
/// Brand name 'MediAssist' and unknown dynamic strings pass through unchanged.
String tr(String english) => AppLocalizations.tr(english);

/// Runtime localization helper supporting 10 Indian languages across the entire app.
class AppLocalizations {
  final String language;

  const AppLocalizations([this.language = 'English']);

  /// Currently selected language code synced from `profileProvider` in `main.dart`.
  static String activeCode = 'en';

  static String codeFor(String language) {
    final l = language.toLowerCase();
    if (l.contains('hindi') || l == 'hi') return 'hi';
    if (l.contains('kannada') || l == 'kn') return 'kn';
    if (l.contains('telugu') || l == 'te') return 'te';
    if (l.contains('tamil') || l == 'ta') return 'ta';
    if (l.contains('marathi') || l == 'mr') return 'mr';
    if (l.contains('bengali') || l == 'bn') return 'bn';
    if (l.contains('gujarati') || l == 'gu') return 'gu';
    if (l.contains('malayalam') || l == 'ml') return 'ml';
    if (l.contains('punjabi') || l == 'pa') return 'pa';
    return 'en';
  }

  static void setActiveLanguage(String language) {
    activeCode = codeFor(language);
  }

  static String tr(String english) {
    if (activeCode == 'en') return english;
    return kAppTranslationsByLang[activeCode]?[english] ?? english;
  }

  String get _code => codeFor(language);

  /// BCP-47 speech recognition code for Web Speech API.
  static String speechCodeFor(String language) {
    final l = language.toLowerCase();
    if (l.contains('pure hindi') || l == 'hindi' || l == 'hi') return 'hi-IN';
    if (l.contains('kannada') || l == 'kn') return 'kn-IN';
    if (l.contains('telugu') || l == 'te') return 'te-IN';
    if (l.contains('tamil') || l == 'ta') return 'ta-IN';
    if (l.contains('marathi') || l == 'mr') return 'mr-IN';
    if (l.contains('bengali') || l == 'bn') return 'bn-IN';
    if (l.contains('gujarati') || l == 'gu') return 'gu-IN';
    if (l.contains('malayalam') || l == 'ml') return 'ml-IN';
    if (l.contains('punjabi') || l == 'pa') return 'pa-IN';
    if (l.contains('pure english')) return 'en-US';
    return 'en-IN';
  }

  bool get isHindi => _code == 'hi';

  String _t(Map<String, String> map) => map[_code] ?? map['en']!;

  String get quickAccess => _t({
        'en': 'QUICK ACCESS',
        'hi': 'त्वरित पहुँच',
        'kn': 'ತ್ವರಿತ ಪ್ರವೇಶ',
        'te': 'త్వరిత ప్రాప్యత',
        'ta': 'விரைவு அணுகல்',
        'mr': 'त्वरित प्रवेश',
        'bn': 'দ্রুত অ্যাক্সেস',
        'gu': 'ઝડપી ઍક્સેસ',
        'ml': 'വേഗത്തിലുള്ള പ്രവേശനം',
        'pa': 'ਤੁਰੰਤ ਪਹੁੰਚ',
      });

  String get opdVisits => _t({
        'en': 'OPD Visits',
        'hi': 'OPD विज़िट',
        'kn': 'OPD ಭೇಟಿಗಳು',
        'te': 'OPD సందర్శనలు',
        'ta': 'OPD வருகைகள்',
        'mr': 'OPD भेटी',
        'bn': 'OPD ভিজিট',
        'gu': 'OPD મુલાકાત',
        'ml': 'OPD സന്ദർശനങ്ങൾ',
        'pa': 'OPD ਮੁਲਾਕਾਤਾਂ',
      });

  String get labReports => _t({
        'en': 'Lab Reports',
        'hi': 'लैब रिपोर्ट',
        'kn': 'ಲ್ಯಾಬ್ ವರದಿಗಳು',
        'te': 'ల్యాబ్ రిపోర్ట్‌లు',
        'ta': 'ஆய்வக அறிக்கைகள்',
        'mr': 'लॅब अहवाल',
        'bn': 'ল্যাব রিপোর্ট',
        'gu': 'લેબ રિપોર્ટ',
        'ml': 'ലാബ് റിപ്പോർട്ടുകൾ',
        'pa': 'ਲੈਬ ਰਿਪੋਰਟਾਂ',
      });

  String get rxRecords => _t({
        'en': 'Rx Records',
        'hi': 'पर्चे (Rx)',
        'kn': 'ಔಷಧಿ ಚೀಟಿ',
        'te': 'ప్రిస్క్రిప్షన్‌లు',
        'ta': 'மருந்துச் சீட்டு',
        'mr': 'प्रिस्क्रिप्शन',
        'bn': 'প্রেসক্রিপশন',
        'gu': 'પ્રિસ્ક્રિપ્શન',
        'ml': 'പ്രിസ്ക്രിപ്ഷൻ',
        'pa': 'ਨੁਸਖ਼ੇ (Rx)',
      });

  String get doctorQr => _t({
        'en': 'Doctor QR',
        'hi': 'डॉक्टर QR',
        'kn': 'ವೈದ್ಯ QR',
        'te': 'డాక్టర్ QR',
        'ta': 'மருத்துவர் QR',
        'mr': 'डॉक्टर QR',
        'bn': 'ডাক্তার QR',
        'gu': 'ડૉક્ટર QR',
        'ml': 'ഡോക്ടർ QR',
        'pa': 'ਡਾਕਟਰ QR',
      });

  String get startClinicalIntake => _t({
        'en': 'Start Clinical Intake',
        'hi': 'क्लिनिकल इनटेक शुरू करें',
        'kn': 'ಕ್ಲಿನಿಕಲ್ ಇಂಟೇಕ್ ಪ್ರಾರಂಭಿಸಿ',
        'te': 'క్లినికల్ ఇన్‌టేక్ ప్రారంభించండి',
        'ta': 'மருத்துவப் பதிவைத் தொடங்கு',
        'mr': 'क्लिनिकल इनटेक सुरू करा',
        'bn': 'ক্লিনিক্যাল ইনটেক শুরু করুন',
        'gu': 'ક્લિનિકલ ઇનટેક શરૂ કરો',
        'ml': 'ക്ലിനിക്കൽ ഇന്റേക്ക് തുടങ്ങുക',
        'pa': 'ਕਲੀਨਿਕਲ ਇਨਟੇਕ ਸ਼ੁਰੂ ਕਰੋ',
      });

  String get talkToMediAssist => _t({
        'en': 'Talk to MediAssist',
        'hi': 'MediAssist से बात करें',
        'kn': 'MediAssist ಜೊತೆ ಮಾತನಾಡಿ',
        'te': 'MediAssist తో మాట్లాడండి',
        'ta': 'MediAssist உடன் பேசுங்கள்',
        'mr': 'MediAssist शी बोला',
        'bn': 'MediAssist-এর সাথে কথা বলুন',
        'gu': 'MediAssist સાથે વાત કરો',
        'ml': 'MediAssist-നോട് സംസാരിക്കുക',
        'pa': 'MediAssist ਨਾਲ ਗੱਲ ਕਰੋ',
      });

  String get intakeHeroDesc => _t({
        'en': 'Speak symptoms naturally — clinical AI formats doctor-ready SOAP notes before your turn.',
        'hi': 'अपने लक्षण बोलें — AI डॉक्टर के लिए तैयार SOAP नोट्स बनाएगा।',
        'kn': 'ನಿಮ್ಮ ಲಕ್ಷಣಗಳನ್ನು ಮಾತನಾಡಿ — AI ವೈದ್ಯರಿಗೆ ಸಿದ್ಧವಾದ SOAP ಟಿಪ್ಪಣಿಗಳನ್ನು ರಚಿಸುತ್ತದೆ.',
        'te': 'మీ లక్షణాలను చెప్పండి — AI డాక్టర్‌కు సిద్ధమైన SOAP నోట్లను తయారు చేస్తుంది.',
        'ta': 'உங்கள் அறிகுறிகளைப் பேசுங்கள் — AI மருத்துவருக்கான SOAP குறிப்புகளை உருவாக்கும்.',
        'mr': 'तुमची लक्षणे सांगा — AI डॉक्टरांसाठी तयार SOAP नोट्स तयार करेल.',
        'bn': 'আপনার লক্ষণ বলুন — AI ডাক্তারের জন্য SOAP নোট তৈরি করবে।',
        'gu': 'તમારા લક્ષણો બોલો — AI ડૉક્ટર માટે SOAP નોટ્સ બનાવશે.',
        'ml': 'ലക്ഷണങ്ങൾ പറയൂ — AI ഡോക്ടർക്കുള്ള SOAP കുറിപ്പുകൾ തയ്യാറാക്കും.',
        'pa': 'ਆਪਣੇ ਲੱਛਣ ਬੋਲੋ — AI ਡਾਕਟਰ ਲਈ SOAP ਨੋਟਸ ਤਿਆਰ ਕਰੇਗਾ।',
      });

  String get languageSupport => _t({
        'en': '10 Indian languages supported',
        'hi': '10 भारतीय भाषाओं का समर्थन',
        'kn': '10 ಭಾರತೀಯ ಭಾಷೆಗಳು',
        'te': '10 భారతీయ భాషలు',
        'ta': '10 இந்திய மொழிகள்',
        'mr': '10 भारतीय भाषा समर्थित',
        'bn': '১০টি ভারতীয় ভাষা সমর্থিত',
        'gu': '10 ભારતીય ભાષાઓ',
        'ml': '10 ഇന്ത്യൻ ഭാഷകൾ',
        'pa': '10 ਭਾਰਤੀ ਭਾਸ਼ਾਵਾਂ',
      });

  String get summaryGrade => _t({
        'en': 'Physician-grade summary',
        'hi': 'डॉक्टर-स्तरीय सारांश',
        'kn': 'ವೈದ್ಯಕೀಯ ಮಟ್ಟದ ಸಾರಾಂಶ',
        'te': 'వైద్య స్థాయి సారాంశం',
        'ta': 'மருத்துவர் தர சுருக்கம்',
        'mr': 'डॉक्टर-स्तरीय सारांश',
        'bn': 'চিকিৎসক-মানের সারাংশ',
        'gu': 'ડૉક્ટર-સ્તરનો સારાંશ',
        'ml': 'ഡോക്ടർ നിലവാര സംഗ്രഹം',
        'pa': 'ਡਾਕਟਰ-ਪੱਧਰੀ ਸਾਰ',
      });

  String get aiClinicalIntakeHub => _t({
        'en': 'AI Clinical Intake & Consultation Hub',
        'hi': 'AI क्लिनिकल इनटेक और परामर्श केंद्र',
        'kn': 'AI ಕ್ಲಿನಿಕಲ್ ಇಂಟೇಕ್ ಕೇಂದ್ರ',
        'te': 'AI క్లినికల్ ఇన్‌టేక్ కేంద్రం',
        'ta': 'AI மருத்துவ ஆலோசனை மையம்',
        'mr': 'AI क्लिनिकल इनटेक केंद्र',
        'bn': 'AI ক্লিনিক্যাল ইনটেক হাব',
        'gu': 'AI ક્લિનિકલ ઇનટેક કેન્દ્ર',
        'ml': 'AI ക്ലിനിക്കൽ ഇന്റേക്ക് ഹബ്',
        'pa': 'AI ਕਲੀਨਿਕਲ ਇਨਟੇਕ ਹੱਬ',
      });

  String get clinicalWorkflow => _t({
        'en': 'CLINICAL WORKFLOW',
        'hi': 'क्लिनिकल प्रक्रिया',
        'kn': 'ಕ್ಲಿನಿಕಲ್ ಪ್ರಕ್ರಿಯೆ',
        'te': 'క్లినికల్ ప్రక్రియ',
        'ta': 'மருத்துவ செயல்முறை',
        'mr': 'क्लिनिकल प्रक्रिया',
        'bn': 'ক্লিনিক্যাল প্রক্রিয়া',
        'gu': 'ક્લિનિકલ પ્રક્રિયા',
        'ml': 'ക്ലിനിക്കൽ പ്രക്രിയ',
        'pa': 'ਕਲੀਨਿਕਲ ਪ੍ਰਕਿਰਿਆ',
      });

  String get stepSymptoms => _t({
        'en': 'Symptoms', 'hi': 'लक्षण', 'kn': 'ಲಕ್ಷಣಗಳು', 'te': 'లక్షణాలు',
        'ta': 'அறிகுறிகள்', 'mr': 'लक्षणे', 'bn': 'লক্ষণ', 'gu': 'લક્ષણો',
        'ml': 'ലക്ഷണങ്ങൾ', 'pa': 'ਲੱਛਣ',
      });
  String get stepReports => _t({
        'en': 'Reports', 'hi': 'रिपोर्ट', 'kn': 'ವರದಿಗಳು', 'te': 'రిపోర్ట్‌లు',
        'ta': 'அறிக்கைகள்', 'mr': 'अहवाल', 'bn': 'রিপোর্ট', 'gu': 'રિપોર્ટ',
        'ml': 'റിപ്പോർട്ടുകൾ', 'pa': 'ਰਿਪੋਰਟਾਂ',
      });
  String get stepSummary => _t({
        'en': 'Summary', 'hi': 'सारांश', 'kn': 'ಸಾರಾಂಶ', 'te': 'సారాంశం',
        'ta': 'சுருக்கம்', 'mr': 'सारांश', 'bn': 'সারাংশ', 'gu': 'સારાંશ',
        'ml': 'സംഗ്രഹം', 'pa': 'ਸਾਰ',
      });
  String get stepDoctor => _t({
        'en': 'Doctor', 'hi': 'डॉक्टर', 'kn': 'ವೈದ್ಯರು', 'te': 'డాక్టర్',
        'ta': 'மருத்துவர்', 'mr': 'डॉक्टर', 'bn': 'ডাক্তার', 'gu': 'ડૉક્ટર',
        'ml': 'ഡോക്ടർ', 'pa': 'ਡਾਕਟਰ',
      });

  String get exploreTitle => _t({
        'en': 'Explore MediAssist', 'hi': 'MediAssist एक्सप्लोर करें',
        'kn': 'MediAssist ಅನ್ವೇಷಿಸಿ', 'te': 'MediAssist అన్వేషించండి',
        'ta': 'MediAssist ஆராயுங்கள்', 'mr': 'MediAssist एक्सप्लोर करा',
        'bn': 'MediAssist অন্বেষণ করুন', 'gu': 'MediAssist એક્સપ્લોર કરો',
        'ml': 'MediAssist പര്യവേക്ഷണം', 'pa': 'MediAssist ਵੇਖੋ',
      });
  String get exploreSubtitle => _t({
        'en': 'Hospital & digital health services', 'hi': 'अस्पताल और डिजिटल स्वास्थ्य सेवाएँ',
        'kn': 'ಆಸ್ಪತ್ರೆ ಮತ್ತು ಡಿಜಿಟಲ್ ಆರೋಗ್ಯ ಸೇವೆಗಳು', 'te': 'ఆసుపత్రి & డిజిటల్ ఆరోగ్య సేవలు',
        'ta': 'மருத்துவமனை & டிஜிட்டல் சுகாதார சேவைகள்', 'mr': 'रुग्णालय व डिजिटल आरोग्य सेवा',
        'bn': 'হাসপাতাল ও ডিজিটাল স্বাস্থ্য সেবা', 'gu': 'હોસ્પિટલ અને ડિજિટલ આરોગ્ય સેવાઓ',
        'ml': 'ആശുപത്രി & ഡിജിറ്റൽ ആരോഗ്യ സേവനങ്ങൾ', 'pa': 'ਹਸਪਤਾਲ ਅਤੇ ਡਿਜੀਟਲ ਸਿਹਤ ਸੇਵਾਵਾਂ',
      });

  String get navHome => _t({
        'en': 'Home', 'hi': 'होम', 'kn': 'ಮುಖಪುಟ', 'te': 'హోమ్',
        'ta': 'முகப்பு', 'mr': 'होम', 'bn': 'হোম', 'gu': 'હોમ',
        'ml': 'ഹോം', 'pa': 'ਹੋਮ',
      });
  String get navOpdQueue => _t({
        'en': 'OPD Queue', 'hi': 'OPD कतार', 'kn': 'OPD ಸರತಿ', 'te': 'OPD క్యూ',
        'ta': 'OPD வரிசை', 'mr': 'OPD रांग', 'bn': 'OPD সারি', 'gu': 'OPD કતાર',
        'ml': 'OPD ക്യൂ', 'pa': 'OPD ਕਤਾਰ',
      });
  String get navRecords => _t({
        'en': 'Records', 'hi': 'रिकॉर्ड', 'kn': 'ದಾಖಲೆಗಳು', 'te': 'రికార్డులు',
        'ta': 'பதிவுகள்', 'mr': 'नोंदी', 'bn': 'রেকর্ড', 'gu': 'રેકોર્ડ',
        'ml': 'രേഖകൾ', 'pa': 'ਰਿਕਾਰਡ',
      });
  String get navAccount => _t({
        'en': 'Account', 'hi': 'खाता', 'kn': 'ಖಾತೆ', 'te': 'ఖాతా',
        'ta': 'கணக்கு', 'mr': 'खाते', 'bn': 'অ্যাকাউন্ট', 'gu': 'ખાતું',
        'ml': 'അക്കൗണ്ട്', 'pa': 'ਖਾਤਾ',
      });

  String get voiceIntakeTitle => _t({
        'en': 'Clinical Voice Intake', 'hi': 'क्लिनिकल वॉइस इनटेक',
        'kn': 'ಕ್ಲಿನಿಕಲ್ ಧ್ವನಿ ಇಂಟೇಕ್', 'te': 'క్లినికల్ వాయిస్ ఇన్‌టేక్',
        'ta': 'மருத்துவ குரல் பதிவு', 'mr': 'क्लिनिकल व्हॉइस इनटेक',
        'bn': 'ক্লিনিক্যাল ভয়েস ইনটেক', 'gu': 'ક્લિનિકલ વૉઇસ ઇનટેક',
        'ml': 'ക്ലിനിക്കൽ വോയ്‌സ് ഇന്റേക്ക്', 'pa': 'ਕਲੀਨਿਕਲ ਵੌਇਸ ਇਨਟੇਕ',
      });
  String get voiceIntakeSubtitle => _t({
        'en': 'Speak naturally in any of 10 Indian languages',
        'hi': '10 भारतीय भाषाओं में से किसी में भी बोलें',
        'kn': '10 ಭಾರತೀಯ ಭಾಷೆಗಳಲ್ಲಿ ಮಾತನಾಡಿ',
        'te': '10 భారతీయ భాషలలో మాట్లాడండి',
        'ta': '10 இந்திய மொழிகளில் பேசுங்கள்',
        'mr': '10 भारतीय भाषांमध्ये बोला',
        'bn': '১০টি ভারতীয় ভাষায় কথা বলুন',
        'gu': '10 ભારતીય ભાષાઓમાં બોલો',
        'ml': '10 ഇന്ത്യൻ ഭാഷകളിൽ സംസാരിക്കുക',
        'pa': '10 ਭਾਰਤੀ ਭਾਸ਼ਾਵਾਂ ਵਿੱਚ ਬੋਲੋ',
      });
  String get generateReport => _t({
        'en': 'Generate Doctor-Ready Report', 'hi': 'डॉक्टर-रेडी रिपोर्ट बनाएँ',
        'kn': 'ವೈದ್ಯಕೀಯ ವರದಿ ರಚಿಸಿ', 'te': 'డాక్టర్ రిపోర్ట్ తయారు చేయండి',
        'ta': 'மருத்துவ அறிக்கை உருவாக்கு', 'mr': 'डॉक्टर-रेडी अहवाल तयार करा',
        'bn': 'ডাক্তার-রেডি রিপোর্ট তৈরি করুন', 'gu': 'ડૉક્ટર-રેડી રિપોર્ટ બનાવો',
        'ml': 'ഡോക്ടർ റിപ്പോർട്ട് തയ്യാറാക്കുക', 'pa': 'ਡਾਕਟਰ-ਰੈਡੀ ਰਿਪੋਰਟ ਬਣਾਓ',
      });

  String get medicalRecordsTitle => _t({
        'en': 'Health Vault & Records', 'hi': 'स्वास्थ्य रिकॉर्ड तिजोरी',
        'kn': 'ಆರೋಗ್ಯ ದಾಖಲೆಗಳು', 'te': 'ఆరోగ్య రికార్డులు',
        'ta': 'மருத்துவப் பதிவுகள்', 'mr': 'आरोग्य नोंदी',
        'bn': 'স্বাস্থ্য রেকর্ড', 'gu': 'આરોગ્ય રેકોર્ડ',
        'ml': 'ആരോഗ്യ രേഖകൾ', 'pa': 'ਸਿਹਤ ਰਿਕਾਰਡ',
      });

  String get uploadDocument => _t({
        'en': 'Upload Document', 'hi': 'दस्तावेज़ अपलोड करें',
        'kn': 'ದಾಖಲೆ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ', 'te': 'డాక్యుమెంట్ అప్‌లోడ్ చేయండి',
        'ta': 'ஆவணம் பதிவேற்றுக', 'mr': 'कागदपत्र अपलोड करा',
        'bn': 'নথি আপলোড করুন', 'gu': 'દસ્તાવેજ અપલોડ કરો',
        'ml': 'രേഖ അപ്‌ലോഡ് ചെയ്യുക', 'pa': 'ਦਸਤਾਵੇਜ਼ ਅੱਪਲੋਡ ਕਰੋ',
      });

  String get clinicalReportTitle => _t({
        'en': 'Doctor-Ready Clinical Report', 'hi': 'डॉक्टर-रेडी क्लिनिकल रिपोर्ट',
        'kn': 'ವೈದ್ಯರಿಗೆ ಸಿದ್ಧ ಕ್ಲಿನಿಕಲ್ ವರದಿ', 'te': 'డాక్టర్ క్లినికల్ రిపోర్ట్',
        'ta': 'மருத்துவ அறிக்கை', 'mr': 'डॉक्टर-रेडी क्लिनिकल अहवाल',
        'bn': 'ডাক্তার-রেডি ক্লিনিক্যাল রিপোর্ট', 'gu': 'ડૉક્ટર-રેડી ક્લિનિકલ રિપોર્ટ',
        'ml': 'ഡോക്ടർ ക്ലിനിക്കൽ റിപ്പോർട്ട്', 'pa': 'ਡਾਕਟਰ-ਰੈਡੀ ਕਲੀਨਿਕਲ ਰਿਪੋਰਟ',
      });

  String get uploadedOcrSection => _t({
        'en': 'Uploaded Records (AI OCR Extracted)', 'hi': 'अपलोड किए गए रिकॉर्ड (AI OCR)',
        'kn': 'ಅಪ್‌ಲೋಡ್ ಮಾಡಿದ ದಾಖಲೆಗಳು (AI OCR)', 'te': 'అప్‌లోడ్ చేసిన రికార్డులు (AI OCR)',
        'ta': 'பதிவேற்றிய பதிவுகள் (AI OCR)', 'mr': 'अपलोड केलेल्या नोंदी (AI OCR)',
        'bn': 'আপলোড করা রেকর্ড (AI OCR)', 'gu': 'અપલોડ કરેલા રેકોર્ડ (AI OCR)',
        'ml': 'അപ്‌ലോഡ് ചെയ്ത രേഖകൾ (AI OCR)', 'pa': 'ਅੱਪਲੋਡ ਕੀਤੇ ਰਿਕਾਰਡ (AI OCR)',
      });

  String get doneReturnDashboard => _t({
        'en': 'Done & Return to Dashboard', 'hi': 'हो गया, डैशबोर्ड पर लौटें',
        'kn': 'ಮುಗಿಯಿತು, ಡ್ಯಾಶ್‌ಬೋರ್ಡ್‌ಗೆ ಹಿಂತಿರುಗಿ', 'te': 'పూర్తయింది, డ్యాష్‌బోర్డ్‌కు వెళ్లండి',
        'ta': 'முடிந்தது, முகப்புக்குச் செல்லவும்', 'mr': 'पूर्ण झाले, डॅशबोर्डवर परत जा',
        'bn': 'সম্পন্ন, ড্যাশবোর্ডে ফিরুন', 'gu': 'પૂર્ણ, ડૅશબોર્ડ પર પાછા જાઓ',
        'ml': 'പൂർത്തിയായി, ഡാഷ്‌ബോർഡിലേക്ക് മടങ്ങുക', 'pa': 'ਹੋ ਗਿਆ, ਡੈਸ਼ਬੋਰਡ ’ਤੇ ਵਾਪਸ ਜਾਓ',
      });

  String get languagePreferencesTitle => _t({
        'en': 'Language Preferences', 'hi': 'भाषा प्राथमिकताएँ',
        'kn': 'ಭಾಷಾ ಆದ್ಯತೆಗಳು', 'te': 'భాషా ప్రాధాన్యతలు',
        'ta': 'மொழி விருப்பங்கள்', 'mr': 'भाषा प्राधान्यक्रम',
        'bn': 'ভাষার পছন্দসমূহ', 'gu': 'ભાષા પસંદગીઓ',
        'ml': 'ഭാഷാ മുൻഗണനകൾ', 'pa': 'ਭਾਸ਼ਾ ਤਰਜੀਹਾਂ',
      });

  String get saveLanguageButton => _t({
        'en': 'Save Language Preferences', 'hi': 'भाषा प्राथमिकताएँ सहेजें',
        'kn': 'ಭಾಷಾ ಆದ್ಯತೆಗಳನ್ನು ಉಳಿಸಿ', 'te': 'భాషా ప్రాధాన్యతలను సేవ్ చేయండి',
        'ta': 'மொழி விருப்பங்களைச் சேமி', 'mr': 'भाषा प्राधान्यक्रम जतन करा',
        'bn': 'ভাষার পছন্দ সংরক্ষণ করুন', 'gu': 'ભાષા પસંદગીઓ સાચવો',
        'ml': 'ഭാഷാ മുൻഗണനകൾ സംരക്ഷിക്കുക', 'pa': 'ਭਾਸ਼ਾ ਤਰਜੀਹਾਂ ਸੁਰੱਖਿਅਤ ਕਰੋ',
      });

  String get hpiLabel => _t({
        'en': 'History of Present Illness (HPI):', 'hi': 'वर्तमान बीमारी का इतिहास (HPI):',
        'kn': 'ಪ್ರಸ್ತುತ ಅನಾರೋಗ್ಯದ ಇತಿಹಾಸ (HPI):', 'te': 'ప్రస్తుత అనారోగ్య చరిత్ర (HPI):',
        'ta': 'தற்போதைய உடல்நிலை வரலாறு (HPI):', 'mr': 'सध्याच्या आजाराचा इतिहास (HPI):',
        'bn': 'বর্তমান অসুস্থতার ইতিহাস (HPI):', 'gu': 'વર્તમાન બીમારીનો ઇતિહાસ (HPI):',
        'ml': 'നിലവിലെ രോഗചരിത്രം (HPI):', 'pa': 'ਮੌਜੂਦਾ ਬਿਮਾਰੀ ਦਾ ਇਤਿਹਾਸ (HPI):',
      });

  String get patientAccountTitle => _t({
        'en': 'Patient Account', 'hi': 'मरीज़ खाता',
        'kn': 'ರೋಗಿಯ ಖಾತೆ', 'te': 'రోగి ఖాతా',
        'ta': 'நோயாளி கணக்கு', 'mr': 'रुग्ण खाते',
        'bn': 'রোগীর অ্যাকাউন্ট', 'gu': 'દર્દીનું ખાતું',
        'ml': 'രോഗിയുടെ അക്കൗണ്ട്', 'pa': 'ਮਰੀਜ਼ ਖਾਤਾ',
      });

  String get signInTitle => _t({
        'en': 'Sign In', 'hi': 'साइन इन करें',
        'kn': 'ಸೈನ್ ಇನ್', 'te': 'సైన్ ఇన్',
        'ta': 'உள்நுழைக', 'mr': 'साइन इन करा',
        'bn': 'সাইন ইন', 'gu': 'સાઇન ઇન કરો',
        'ml': 'സൈൻ ഇൻ', 'pa': 'ਸਾਈਨ ਇਨ ਕਰੋ',
      });

  String get createAccountTitle => _t({
        'en': 'Create New Account', 'hi': 'नया खाता बनाएँ',
        'kn': 'ಹೊಸ ಖಾತೆ ರಚಿಸಿ', 'te': 'కొత్త ఖాతా తెరవండి',
        'ta': 'புதிய கணக்கை உருவாக்கு', 'mr': 'नवीन खाते तयार करा',
        'bn': 'নতুন অ্যাকাউন্ট তৈরি করুন', 'gu': 'નવું ખાતું બનાવો',
        'ml': 'പുതിയ അക്കൗണ്ട് സൃഷ്ടിക്കുക', 'pa': 'ਨਵਾਂ ਖਾਤਾ ਬਣਾਓ',
      });

  String get privacyConsentTitle => _t({
        'en': 'Privacy & Consent', 'hi': 'गोपनीयता और सहमति',
        'kn': 'ಗೌಪ್ಯತೆ ಮತ್ತು ಒಪ್ಪಿಗೆ', 'te': 'గోప్యత & సమ్మతి',
        'ta': 'தனியுரிமை & ஒப்புதல்', 'mr': 'गोपनीयता आणि संमती',
        'bn': 'গোপনীয়তা ও সম্মতি', 'gu': 'ગોપનીયતા અને સંમતિ',
        'ml': 'സ്വകാര്യത & സമ്മതം', 'pa': 'ਪਰਦੇਦਾਰੀ ਅਤੇ ਸਹਿਮਤੀ',
      });

  String get downloadArchive => _t({
        'en': 'Download My Health Archive (JSON)', 'hi': 'मेरा स्वास्थ्य डेटा डाउनलोड करें (JSON)',
        'kn': 'ನನ್ನ ಆರೋಗ್ಯ ಡೇಟಾ ಡೌನ್‌ಲೋಡ್ ಮಾಡಿ (JSON)', 'te': 'నా ఆరోగ్య డేటా డౌన్‌లోడ్ చేయండి (JSON)',
        'ta': 'என் மருத்துவத் தரவைப் பதிவிறக்க (JSON)', 'mr': 'माझा आरोग्य डेटा डाउनलोड करा (JSON)',
        'bn': 'আমার স্বাস্থ্য ডেটা ডাউনলোড করুন (JSON)', 'gu': 'મારો આરોગ્ય ડેટા ડાઉનલોડ કરો (JSON)',
        'ml': 'എന്റെ ആരോഗ്യ ഡാറ്റ ഡൗൺലോഡ് ചെയ്യുക (JSON)', 'pa': 'ਮੇਰਾ ਸਿਹਤ ਡੇਟਾ ਡਾਊਨਲੋਡ ਕਰੋ (JSON)',
      });

  String get revokeAllConsents => _t({
        'en': 'Revoke All Active Consents', 'hi': 'सभी सक्रिय सहमति रद्द करें',
        'kn': 'ಎಲ್ಲಾ ಸಕ್ರಿಯ ಒಪ್ಪಿಗೆಗಳನ್ನು ರದ್ದುಗೊಳಿಸಿ', 'te': 'అన్ని సమ్మతులను రద్దు చేయండి',
        'ta': 'அனைத்து ஒப்புதல்களையும் ரத்து செய்', 'mr': 'सर्व सक्रिय संमती रद्द करा',
        'bn': 'সব সক্রিয় সম্মতি বাতিল করুন', 'gu': 'બધી સક્રિય સંમતિઓ રદ કરો',
        'ml': 'എല്ലാ സമ്മതങ്ങളും റദ്ദാക്കുക', 'pa': 'ਸਾਰੀਆਂ ਸਰਗਰਮ ਸਹਿਮਤੀਆਂ ਰੱਦ ਕਰੋ',
      });

  String get deleteAccountData => _t({
        'en': 'Delete My Account & Erase All Data', 'hi': 'मेरा खाता और डेटा हटाएँ',
        'kn': 'ನನ್ನ ಖಾತೆ ಮತ್ತು ಡೇಟಾ ಅಳಿಸಿ', 'te': 'నా ఖాతా & డేటా తొలగించండి',
        'ta': 'என் கணக்கு & தரவை நீக்கு', 'mr': 'माझे खाते आणि डेटा हटवा',
        'bn': 'আমার অ্যাকাউন্ট ও ডেটা মুছুন', 'gu': 'મારું ખાતું અને બધો ડેટા કાઢી નાખો',
        'ml': 'എന്റെ അക്കൗണ്ടും ഡാറ്റയും മായ്ക്കുക', 'pa': 'ਮੇਰਾ ਖਾਤਾ ਅਤੇ ਸਾਰਾ ਡੇਟਾ ਮਿਟਾਓ',
      });

  String get opdVisitsTitle => _t({
        'en': 'OPD Visits History', 'hi': 'OPD विज़िट इतिहास',
        'kn': 'OPD ಭೇಟಿ ಇತಿಹಾಸ', 'te': 'OPD సందర్శనల చరిత్ర',
        'ta': 'OPD வருகை வரலாறு', 'mr': 'OPD भेटीचा इतिहास',
        'bn': 'OPD ভিজিট ইতিহাস', 'gu': 'OPD મુલાકાત ઇતિહાસ',
        'ml': 'OPD സന്ദർശന ചരിത്രം', 'pa': 'OPD ਮੁਲਾਕਾਤ ਇਤਿਹਾਸ',
      });

  String get docPreviewTitle => _t({
        'en': 'Document Preview & Category', 'hi': 'दस्तावेज़ पूर्वावलोकन',
        'kn': 'ದಾಖಲೆ ಮುನ್ನೋಟ', 'te': 'డాక్యుమెంట్ ప్రివ్యూ',
        'ta': 'ஆவண முன்னோட்டம்', 'mr': 'कागदपत्र पूर्वावलोकन',
        'bn': 'নথি প্রাকদর্শন', 'gu': 'દસ્તાવેજ પૂર્વાવલોકન',
        'ml': 'രേഖാ പ്രിവ്യൂ', 'pa': 'ਦਸਤਾਵੇਜ਼ ਝਲਕ',
      });

  String get scanPatientQrTitle => _t({
        'en': 'Scan Patient QR Code', 'hi': 'मरीज़ QR कोड स्कैन करें',
        'kn': 'ರೋಗಿಯ QR ಕೋಡ್ ಸ್ಕ್ಯಾನ್ ಮಾಡಿ', 'te': 'రోగి QR కోడ్ స్కాన్ చేయండి',
        'ta': 'நோயாளி QR குறியீட்டை ஸ்கேன் செய்', 'mr': 'रुग्णाचा QR कोड स्कॅन करा',
        'bn': 'রোগীর QR কোড স্ক্যান করুন', 'gu': 'દર્દીનો QR કોડ સ્કેન કરો',
        'ml': 'രോഗിയുടെ QR കോഡ് സ്കാൻ ചെയ്യുക', 'pa': 'ਮਰੀਜ਼ ਦਾ QR ਕੋਡ ਸਕੈਨ ਕਰੋ',
      });

  String get lookupPatientPhoneTitle => _t({
        'en': 'Lookup Patient by Phone + OTP', 'hi': 'फ़ोन + OTP से मरीज़ खोजें',
        'kn': 'ಫೋನ್ + OTP ಮೂಲಕ ರೋಗಿ ಹುಡುಕಿ', 'te': 'ఫోన్ + OTP ద్వారా రోగిని వెతకండి',
        'ta': 'தொலைபேசி + OTP மூலம் நோயாளி தேடு', 'mr': 'फोन + OTP द्वारे रुग्ण शोधा',
        'bn': 'ফোন + OTP দিয়ে রোগী খুঁজুন', 'gu': 'ફોન + OTP દ્વારા દર્દી શોધો',
        'ml': 'ഫോൺ + OTP വഴി രോഗിയെ കണ്ടെത്തുക', 'pa': 'ਫ਼ੋਨ + OTP ਨਾਲ ਮਰੀਜ਼ ਲੱਭੋ',
      });

  String get summariesReviewed => _t({
        'en': 'Summaries Reviewed', 'hi': 'देखी गई रिपोर्ट',
        'kn': 'ಪರಿಶೀಲಿಸಿದ ವರದಿಗಳು', 'te': 'సమీక్షించిన నివేదికలు',
        'ta': 'பார்த்த அறிக்கைகள்', 'mr': 'तपासलेले अहवाल',
        'bn': 'দেখা রিপোর্ট', 'gu': 'જોયેલા રિપોર્ટ',
        'ml': 'പരിശോധിച്ച റിപ്പോർട്ടുകൾ', 'pa': 'ਦੇਖੀਆਂ ਰਿਪੋਰਟਾਂ',
      });

  String get estTimeSaved => _t({
        'en': 'Est. Time Saved', 'hi': 'बचा हुआ समय',
        'kn': 'ಉಳಿತಾಯವಾದ ಸಮಯ', 'te': 'ఆదా అయిన సమయం',
        'ta': 'சேமித்த நேரம்', 'mr': 'वाचलेला वेळ',
        'bn': 'বাঁচানো সময়', 'gu': 'બચેલો સમય',
        'ml': 'ലാഭിച്ച സമയം', 'pa': 'ਬਚਿਆ ਸਮਾਂ',
      });

  String get myHealthProfile => _t({
        'en': 'My Health Profile', 'hi': 'मेरी स्वास्थ्य प्रोफ़ाइल',
        'kn': 'ನನ್ನ ಆರೋಗ್ಯ ಪ್ರೊಫೈಲ್', 'te': 'నా ఆరోగ్య ప్రొఫైల్',
        'ta': 'என் சுகாதார சுயவிவரம்', 'mr': 'माझी आरोग्य प्रोफाइल',
        'bn': 'আমার স্বাস্থ্য প্রোফাইল', 'gu': 'મારી આરોગ્ય પ્રોફાઇલ',
        'ml': 'എന്റെ ആരോഗ്യ പ്രൊഫൈൽ', 'pa': 'ਮੇਰੀ ਸਿਹਤ ਪ੍ਰੋਫਾਈਲ',
      });

  String get bloodGroup => _t({
        'en': 'Blood Group', 'hi': 'रक्त समूह',
        'kn': 'ರಕ್ತದ ಗುಂಪು', 'te': 'రక్త గ్రూప్',
        'ta': 'இரத்த வகை', 'mr': 'रक्तगट',
        'bn': 'রক্তের গ্রুপ', 'gu': 'બ્લડ ગ્રુપ',
        'ml': 'രക്തഗ്രൂപ്പ്', 'pa': 'ਬਲੱਡ ਗਰੁੱਪ',
      });

  String get emergencyContact => _t({
        'en': 'Emergency Contact', 'hi': 'आपातकालीन संपर्क',
        'kn': 'ತುರ್ತು ಸಂಪರ್ಕ', 'te': 'అత్యవసర సంప్రదింపు',
        'ta': 'அவசரத் தொடர்பு', 'mr': 'आपत्कालीन संपर्क',
        'bn': 'জরুরি যোগাযোগ', 'gu': 'કટોકટી સંપર્ક',
        'ml': 'അടിയന്തര ബന്ധപ്പെടൽ', 'pa': 'ਐਮਰਜੈਂਸੀ ਸੰਪਰਕ',
      });

  String get medicalHistory => _t({
        'en': 'Medical History', 'hi': 'चिकित्सा इतिहास',
        'kn': 'ವೈದ್ಯಕೀಯ ಇತಿಹಾಸ', 'te': 'వైద్య చరిత్ర',
        'ta': 'மருத்துவ வரலாறு', 'mr': 'वैद्यकीय इतिहास',
        'bn': 'চিকিৎসা ইতিহাস', 'gu': 'તબીબી ઇતિહાસ',
        'ml': 'മെഡിക്കൽ ചരിത്രം', 'pa': 'ਮੈਡੀਕਲ ਇਤਿਹਾਸ',
      });

  String get addEntry => _t({
        'en': 'Add Entry', 'hi': 'जोड़ें',
        'kn': 'ಸೇರಿಸಿ', 'te': 'జోడించండి',
        'ta': 'சேர்க்கவும்', 'mr': 'नोंद जोडा',
        'bn': 'যোগ করুন', 'gu': 'ઉમેરો',
        'ml': 'ചേർക്കുക', 'pa': 'ਸ਼ਾਮਲ ਕਰੋ',
      });

  String get noMedicalHistory => _t({
        'en': 'No active medical history recorded on file.',
        'hi': 'कोई सक्रिय चिकित्सा इतिहास दर्ज नहीं है।',
        'kn': 'ಯಾವುದೇ ಸಕ್ರಿಯ ವೈದ್ಯಕೀಯ ಇತಿಹಾಸ ದಾಖಲಾಗಿಲ್ಲ.',
        'te': 'ఎలాంటి వైద్య చరిత్ర నమోదు కాలేదు.',
        'ta': 'மருத்துவ வரலாறு எதுவும் பதிவு செய்யப்படவில்லை.',
        'mr': 'कोणताही सक्रिय वैद्यकीय इतिहास नोंदवलेला नाही.',
        'bn': 'কোনো চিকিৎসা ইতিহাস নথিভুক্ত নেই।',
        'gu': 'કોઈ સક્રિય તબીબી ઇતિહાસ નોંધાયેલ નથી.',
        'ml': 'മെഡിക്കൽ ചരിത്രം ഒന്നും രേഖപ്പെടുത്തിയിട്ടില്ല.',
        'pa': 'ਕੋਈ ਸਰਗਰਮ ਮੈਡੀਕਲ ਇਤਿਹਾਸ ਦਰਜ ਨਹੀਂ ਹੈ।',
      });

  String get accountAndPreferences => _t({
        'en': 'Account & Preferences', 'hi': 'खाता और प्राथमिकताएँ',
        'kn': 'ಖಾತೆ ಮತ್ತು ಆದ್ಯತೆಗಳು', 'te': 'ఖాతా & ప్రాధాన్యతలు',
        'ta': 'கணக்கு & விருப்பங்கள்', 'mr': 'खाते आणि प्राधान्यक्रम',
        'bn': 'অ্যাকাউন্ট ও পছন্দসমূহ', 'gu': 'ખાતું અને પસંદગીઓ',
        'ml': 'അക്കൗണ്ടും മുൻഗണനകളും', 'pa': 'ਖਾਤਾ ਅਤੇ ਤਰਜੀਹਾਂ',
      });

  String get editPersonalInfo => _t({
        'en': 'Edit Personal Information', 'hi': 'व्यक्तिगत जानकारी बदलें',
        'kn': 'ವೈಯಕ್ತಿಕ ಮಾಹಿತಿ ತಿದ್ದುಪಡಿ', 'te': 'వ్యక్తిగత సమాచారం మార్చండి',
        'ta': 'தனிப்பட்ட தகவலைத் திருத்து', 'mr': 'वैयक्तिक माहिती बदला',
        'bn': 'ব্যক্তিগত তথ্য সম্পাদনা করুন', 'gu': 'વ્યક્તિગત માહિતી બદલો',
        'ml': 'വ്യക്തിഗത വിവരങ്ങൾ തിരുത്തുക', 'pa': 'ਨਿੱਜੀ ਜਾਣਕਾਰੀ ਬਦਲੋ',
      });

  String get accountSettingsAbha => _t({
        'en': 'Account Settings & ABHA', 'hi': 'खाता सेटिंग्स और ABHA',
        'kn': 'ಖಾತೆ ಸೆಟ್ಟಿಂಗ್‌ಗಳು & ABHA', 'te': 'ఖాతా సెట్టింగ్‌లు & ABHA',
        'ta': 'கணக்கு அமைப்புகள் & ABHA', 'mr': 'खाते सेटिंग्ज आणि ABHA',
        'bn': 'অ্যাকাউন্ট সেটিংস ও ABHA', 'gu': 'ખાતા સેટિંગ્સ અને ABHA',
        'ml': 'അക്കൗണ്ട് ക്രമീകരണങ്ങൾ & ABHA', 'pa': 'ਖਾਤਾ ਸੈਟਿੰਗਾਂ ਅਤੇ ABHA',
      });

  String get notificationPrefs => _t({
        'en': 'Notification Preferences', 'hi': 'सूचना प्राथमिकताएँ',
        'kn': 'ಅಧಿಸೂಚನೆ ಆದ್ಯತೆಗಳು', 'te': 'నోటిఫికేషన్ ప్రాధాన్యతలు',
        'ta': 'அறிவிப்பு விருப்பங்கள்', 'mr': 'सूचना प्राधान्यक्रम',
        'bn': 'বিজ্ঞপ্তি পছন্দসমূহ', 'gu': 'સૂચના પસંદગીઓ',
        'ml': 'അറിയിപ്പ് മുൻഗണനകൾ', 'pa': 'ਸੂਚਨਾ ਤਰਜੀਹਾਂ',
      });

  String greetingFor(String defaultGreeting) {
    final map = {
      'hi': 'नमस्ते',
      'kn': 'ನಮಸ್ಕಾರ',
      'te': 'నమస్కారం',
      'ta': 'வணக்கம்',
      'mr': 'नमस्कार',
      'bn': 'নমস্কার',
      'gu': 'નમસ્તે',
      'ml': 'നമസ്കാരം',
      'pa': 'ਸਤ ਸ੍ਰੀ ਅਕਾਲ',
    };
    return map[_code] ?? defaultGreeting;
  }
}
