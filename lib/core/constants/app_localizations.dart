/// Runtime localization helper supporting 10 Indian languages across core screens.
class AppLocalizations {
  final String language;

  const AppLocalizations([this.language = 'English']);

  String get _code {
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
