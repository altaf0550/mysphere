import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';

/// Lightweight string table for onboarding, settings, and key Home labels.
///
/// English is the source of truth; other locales fall back to English for
/// missing keys. Full ARB/i18n can replace this later without changing call sites.
class AppCopy {
  AppCopy(this.code);

  final String code;

  String call(String key) {
    final table = _tables[code] ?? _en;
    return table[key] ?? _en[key] ?? key;
  }

  // —— Common ——
  String get skip => call('skip');
  String get continueLabel => call('continue');
  String get available => call('available');
  String get income => call('income');
  String get outflow => call('outflow');
  String get thisMonth => call('this_month');
  String get quickAdd => call('quick_add');
  String get quickAddHint => call('quick_add_hint');
  String get expense => call('expense');
  String get addRecord => call('add_record');
  String get editRecord => call('edit_record');

  // —— Onboarding ——
  String get onboardSkipHint => call('onboard_skip_hint');
  String get startMySphere => call('start_my_sphere');
  String get nameNeededTitle => call('name_needed_title');
  String get nameNeededBody => call('name_needed_body');
  String get welcomeEyebrow => call('welcome_eyebrow');
  String get welcomeTitle => call('welcome_title');
  String get welcomeSubtitle => call('welcome_subtitle');
  String get fullNameLabel => call('full_name');
  String get usernameLabel => call('username');
  String get dobEyebrow => call('dob_eyebrow');
  String get dobTitle => call('dob_title');
  String get dobSubtitle => call('dob_subtitle');
  String get dobHelp => call('dob_help');
  String get cadenceEyebrow => call('cadence_eyebrow');
  String get cadenceTitle => call('cadence_title');
  String get cadenceSubtitle => call('cadence_subtitle');
  String get modulesEyebrow => call('modules_eyebrow');
  String get modulesTitle => call('modules_title');
  String get modulesSubtitle => call('modules_subtitle');

  // —— Settings / features ——
  String get featuresTitle => call('features_title');
  String get featuresIntro => call('features_intro');
  String get incomeRhythm => call('income_rhythm');
  String get alwaysOn => call('always_on');
  String get incomeExpense => call('income_expense');
  String get optionalFeatures => call('optional_features');
  String get languageTitle => call('language_title');
  String get languageIntro => call('language_intro');

  // —— Cadence titles ——
  String cadenceTitleOf(IncomeCadence c) => switch (c) {
    IncomeCadence.daily => call('cadence_daily'),
    IncomeCadence.weekly => call('cadence_weekly'),
    IncomeCadence.monthly => call('cadence_monthly'),
  };

  String cadenceSubtitleOf(IncomeCadence c) => switch (c) {
    IncomeCadence.daily => call('cadence_daily_sub'),
    IncomeCadence.weekly => call('cadence_weekly_sub'),
    IncomeCadence.monthly => call('cadence_monthly_sub'),
  };

  // —— Lend ——
  String get purposeGroupLabel => call('purpose_group');
  String get purposeGroupHint => call('purpose_group_hint');
  String get purposeGroupHelp => call('purpose_group_help');

  static const _en = <String, String>{
    'skip': 'Skip',
    'continue': 'Continue',
    'available': 'Available',
    'income': 'Income',
    'outflow': 'Outflow',
    'this_month': 'This month',
    'quick_add': 'Quick Add',
    'quick_add_hint': 'Choose what you want to record',
    'expense': 'Expense',
    'add_record': 'Add Record',
    'edit_record': 'Edit Record',
    'onboard_skip_hint': 'Skip',
    'start_my_sphere': 'Start My Sphere',
    'name_needed_title': 'Name needed',
    'name_needed_body': 'Enter your full name, or tap Skip.',
    'welcome_eyebrow': 'Welcome',
    'welcome_title': 'Make My Sphere yours',
    'welcome_subtitle':
        'A short setup — skip anytime. You can change this later in Settings.',
    'full_name': 'Full name',
    'username': 'Username (optional)',
    'dob_eyebrow': 'About you',
    'dob_title': 'Date of birth',
    'dob_subtitle': 'Optional. Helps personalise tips later.',
    'dob_help': 'Date of birth',
    'cadence_eyebrow': 'Money in',
    'cadence_title': 'How often do you get paid?',
    'cadence_subtitle':
        'Daily wage, weekly pay, or monthly salary — we tune labels to match.',
    'modules_eyebrow': 'Features',
    'modules_title': 'What do you want to track?',
    'modules_subtitle':
        'Income & expense stay on. Turn on only what you need — less clutter.',
    'features_title': 'Features & money rhythm',
    'features_intro':
        'Show only what you use. Turning a feature off hides it from Home '
        'and Profile — your saved records stay safe.',
    'income_rhythm': 'Income rhythm',
    'always_on': 'Always on',
    'income_expense': 'Income & expense',
    'optional_features': 'Optional features',
    'language_title': 'Language',
    'language_intro':
        'English is the default. Regional languages use Noto Sans for clear scripts.',
    'cadence_daily': 'Daily',
    'cadence_weekly': 'Weekly',
    'cadence_monthly': 'Monthly',
    'cadence_daily_sub': 'Daily wage or day-by-day earnings.',
    'cadence_weekly_sub': 'Paid once a week.',
    'cadence_monthly_sub': 'Salary or monthly income.',
    'purpose_group': 'Purpose group (optional)',
    'purpose_group_hint': 'e.g. House, Bike, Medical',
    'purpose_group_help':
        'Group related borrows (same purpose, different people) for later planning.',
  };

  static const _hi = <String, String>{
    'skip': 'छोड़ें',
    'continue': 'आगे',
    'available': 'उपलब्ध',
    'income': 'आय',
    'outflow': 'खर्च',
    'this_month': 'इस महीने',
    'quick_add': 'जल्दी जोड़ें',
    'quick_add_hint': 'क्या रिकॉर्ड करना है चुनें',
    'expense': 'खर्च',
    'add_record': 'रिकॉर्ड जोड़ें',
    'edit_record': 'रिकॉर्ड बदलें',
    'start_my_sphere': 'My Sphere शुरू करें',
    'name_needed_title': 'नाम ज़रूरी है',
    'name_needed_body': 'पूरा नाम लिखें, या छोड़ें पर टैप करें।',
    'welcome_eyebrow': 'स्वागत',
    'welcome_title': 'My Sphere को अपना बनाएँ',
    'welcome_subtitle':
        'छोटा सेटअप — कभी भी छोड़ सकते हैं। बाद में सेटिंग्स में बदल सकते हैं।',
    'full_name': 'पूरा नाम',
    'username': 'उपयोगकर्ता नाम (वैकल्पिक)',
    'dob_eyebrow': 'आपके बारे में',
    'dob_title': 'जन्म तिथि',
    'dob_subtitle': 'वैकल्पिक। बाद में सुझाव निजी बनाने में मदद।',
    'dob_help': 'जन्म तिथि',
    'cadence_eyebrow': 'पैसे आना',
    'cadence_title': 'आपको कितनी बार भुगतान मिलता है?',
    'cadence_subtitle':
        'रोज़ की मज़दूरी, साप्ताहिक या मासिक वेतन — लेबल उसी के अनुसार।',
    'modules_eyebrow': 'फीचर्स',
    'modules_title': 'आप क्या ट्रैक करना चाहते हैं?',
    'modules_subtitle':
        'आय और खर्च हमेशा चालू। सिर्फ़ ज़रूरी चीज़ें चुनें।',
    'features_title': 'फीचर्स और आय का तरीका',
    'features_intro':
        'सिर्फ़ वही दिखाएँ जो आप इस्तेमाल करते हैं। बंद करने पर होम से छिप जाता है — डेटा सुरक्षित रहता है।',
    'income_rhythm': 'आय का तरीका',
    'always_on': 'हमेशा चालू',
    'income_expense': 'आय और खर्च',
    'optional_features': 'वैकल्पिक फीचर्स',
    'language_title': 'भाषा',
    'language_intro':
        'अंग्रेज़ी डिफ़ॉल्ट है। क्षेत्रीय भाषाओं के लिए Noto Sans फ़ॉन्ट।',
    'cadence_daily': 'रोज़',
    'cadence_weekly': 'साप्ताहिक',
    'cadence_monthly': 'मासिक',
    'cadence_daily_sub': 'रोज़ की मज़दूरी या दैनिक कमाई।',
    'cadence_weekly_sub': 'हफ़्ते में एक बार भुगतान।',
    'cadence_monthly_sub': 'सैलरी या मासिक आय।',
    'purpose_group': 'उद्देश्य समूह (वैकल्पिक)',
    'purpose_group_hint': 'जैसे घर, बाइक, इलाज',
    'purpose_group_help':
        'एक ही मकसद के उधार (अलग लोगों से) को समूह में रखें — बाद की योजना के लिए।',
  };

  static const _te = <String, String>{
    'skip': 'దాటవేయి',
    'continue': 'కొనసాగించు',
    'available': 'అందుబాటు',
    'income': 'ఆదాయం',
    'outflow': 'ఖర్చు',
    'this_month': 'ఈ నెల',
    'quick_add': 'త్వరగా జోడించు',
    'quick_add_hint': 'ఏమి రికార్డ్ చేయాలో ఎంచుకోండి',
    'expense': 'ఖర్చు',
    'add_record': 'రికార్డ్ జోడించు',
    'edit_record': 'రికార్డ్ మార్చు',
    'start_my_sphere': 'My Sphere ప్రారంభించు',
    'name_needed_title': 'పేరు అవసరం',
    'name_needed_body': 'పూర్తి పేరు రాయండి, లేదా దాటవేయి నొక్కండి.',
    'welcome_eyebrow': 'స్వాగతం',
    'welcome_title': 'My Sphere ని మీదిగా చేసుకోండి',
    'welcome_subtitle':
        'చిన్న సెటప్ — ఎప్పుడైనా దాటవేయవచ్చు. తర్వాత సెట్టింగ్స్‌లో మార్చవచ్చు.',
    'full_name': 'పూర్తి పేరు',
    'username': 'యూజర్‌నేమ్ (ఐచ్ఛికం)',
    'dob_eyebrow': 'మీ గురించి',
    'dob_title': 'పుట్టిన తేదీ',
    'dob_subtitle': 'ఐచ్ఛికం. తర్వాత సలహాలు వ్యక్తిగతం చేయడానికి.',
    'dob_help': 'పుట్టిన తేదీ',
    'cadence_eyebrow': 'డబ్బు రావడం',
    'cadence_title': 'మీకు ఎంత తరచుగా జీతం వస్తుంది?',
    'cadence_subtitle':
        'రోజువారీ కూలి, వారం జీతం లేదా నెల జీతం — లేబుల్స్ అలాగే సరిపోతాయి.',
    'modules_eyebrow': 'ఫీచర్లు',
    'modules_title': 'మీరు ఏమి ట్రాక్ చేయాలనుకుంటున్నారు?',
    'modules_subtitle':
        'ఆదాయం & ఖర్చు ఎల్లప్పుడూ ఆన్. అవసరమైనవి మాత్రమే ఎంచుకోండి.',
    'features_title': 'ఫీచర్లు & డబ్బు లయ',
    'features_intro':
        'మీరు ఉపయోగించేవి మాత్రమే చూపండి. ఆఫ్ చేస్తే హోమ్ నుండి దాచబడుతుంది — డేటా సురక్షితం.',
    'income_rhythm': 'ఆదాయ లయ',
    'always_on': 'ఎల్లప్పుడూ ఆన్',
    'income_expense': 'ఆదాయం & ఖర్చు',
    'optional_features': 'ఐచ్ఛిక ఫీచర్లు',
    'language_title': 'భాష',
    'language_intro':
        'ఇంగ్లీష్ డిఫాల్ట్. ప్రాంతీయ భాషలకు Noto Sans ఫాంట్.',
    'cadence_daily': 'రోజువారీ',
    'cadence_weekly': 'వారం',
    'cadence_monthly': 'నెల',
    'cadence_daily_sub': 'రోజువారీ కూలి లేదా రోజు సంపాదన.',
    'cadence_weekly_sub': 'వారానికి ఒకసారి చెల్లింపు.',
    'cadence_monthly_sub': 'జీతం లేదా నెలవారీ ఆదాయం.',
    'purpose_group': 'ఉద్దేశ గ్రూప్ (ఐచ్ఛికం)',
    'purpose_group_hint': 'ఉదా. ఇల్లు, బైక్, వైద్యం',
    'purpose_group_help':
        'ఒకే ఉద్దేశంతో వేర్వేరు వ్యక్తుల నుండి తీసుకున్న అప్పులను గ్రూప్ చేయండి.',
  };

  static const _bn = <String, String>{
    'skip': 'এড়িয়ে যান',
    'continue': 'এগিয়ে যান',
    'available': 'উপলব্ধ',
    'income': 'আয়',
    'outflow': 'ব্যয়',
    'this_month': 'এই মাস',
    'quick_add': 'দ্রুত যোগ',
    'quick_add_hint': 'কী রেকর্ড করবেন বেছে নিন',
    'expense': 'খরচ',
    'add_record': 'রেকর্ড যোগ',
    'edit_record': 'রেকর্ড সম্পাদনা',
    'start_my_sphere': 'My Sphere শুরু',
    'name_needed_title': 'নাম দরকার',
    'name_needed_body': 'পুরো নাম লিখুন, অথবা এড়িয়ে যান ট্যাপ করুন।',
    'welcome_eyebrow': 'স্বাগতম',
    'welcome_title': 'My Sphere কে নিজের করুন',
    'welcome_subtitle':
        'ছোট সেটআপ — যেকোনো সময় এড়িয়ে যেতে পারেন। পরে সেটিংসে বদলাতে পারবেন।',
    'full_name': 'পুরো নাম',
    'username': 'ইউজারনেম (ঐচ্ছিক)',
    'dob_eyebrow': 'আপনার সম্পর্কে',
    'dob_title': 'জন্ম তারিখ',
    'dob_subtitle': 'ঐচ্ছিক। পরে পরামর্শ ব্যক্তিগত করতে সাহায্য করে।',
    'cadence_eyebrow': 'টাকা আসা',
    'cadence_title': 'আপনি কত ঘন ঘন পারিশ্রমিক পান?',
    'cadence_subtitle':
        'দৈনিক মজুরি, সাপ্তাহিক বা মাসিক বেতন — লেবেল সেই অনুযায়ী।',
    'modules_eyebrow': 'ফিচার',
    'modules_title': 'আপনি কী ট্র্যাক করতে চান?',
    'modules_subtitle':
        'আয় ও খরচ সবসময় চালু। শুধু যা দরকার তা চালু রাখুন।',
    'features_title': 'ফিচার ও আয়ের ছন্দ',
    'features_intro':
        'শুধু যা ব্যবহার করেন তা দেখান। বন্ধ করলে হোম থেকে লুকানো হয় — ডেটা নিরাপদ।',
    'income_rhythm': 'আয়ের ছন্দ',
    'always_on': 'সবসময় চালু',
    'income_expense': 'আয় ও খরচ',
    'optional_features': 'ঐচ্ছিক ফিচার',
    'language_title': 'ভাষা',
    'language_intro':
        'ইংরেজি ডিফল্ট। আঞ্চলিক ভাষায় Noto Sans ফন্ট।',
    'cadence_daily': 'দৈনিক',
    'cadence_weekly': 'সাপ্তাহিক',
    'cadence_monthly': 'মাসিক',
    'cadence_daily_sub': 'দৈনিক মজুরি বা দিনের আয়।',
    'cadence_weekly_sub': 'সপ্তাহে একবার পারিশ্রমিক।',
    'cadence_monthly_sub': 'বেতন বা মাসিক আয়।',
    'purpose_group': 'উদ্দেশ্য গ্রুপ (ঐচ্ছিক)',
    'purpose_group_hint': 'যেমন বাড়ি, বাইক, চিকিৎসা',
    'purpose_group_help':
        'একই উদ্দেশ্যে বিভিন্ন মানুষের কাছ থেকে ধার এক গ্রুপে রাখুন।',
  };

  static const _ur = <String, String>{
    'skip': 'چھوڑیں',
    'continue': 'آگے',
    'available': 'دستیاب',
    'income': 'آمدنی',
    'outflow': 'اخراجات',
    'this_month': 'اس مہینے',
    'quick_add': 'جلدی شامل کریں',
    'quick_add_hint': 'کیا ریکارڈ کرنا ہے منتخب کریں',
    'expense': 'خرچ',
    'add_record': 'ریکارڈ شامل کریں',
    'edit_record': 'ریکارڈ تبدیل کریں',
    'start_my_sphere': 'My Sphere شروع کریں',
    'name_needed_title': 'نام درکار ہے',
    'name_needed_body': 'پورا نام لکھیں، یا چھوڑیں پر ٹیپ کریں۔',
    'welcome_eyebrow': 'خوش آمدید',
    'welcome_title': 'My Sphere کو اپنا بنائیں',
    'welcome_subtitle':
        'مختصر سیٹ اپ — کسی بھی وقت چھوڑ سکتے ہیں۔ بعد میں سیٹنگز میں بدل سکتے ہیں۔',
    'full_name': 'پورا نام',
    'username': 'یوزرنیم (اختیاری)',
    'dob_eyebrow': 'آپ کے بارے میں',
    'dob_title': 'تاریخ پیدائش',
    'dob_subtitle': 'اختیاری۔ بعد میں تجاویز ذاتی بنانے میں مدد۔',
    'cadence_eyebrow': 'پیسہ آنا',
    'cadence_title': 'آپ کو کتنی بار ادائیگی ملتی ہے؟',
    'cadence_subtitle':
        'روزانہ مزدوری، ہفتہ وار یا ماہانہ تنخواہ — لیبل اسی کے مطابق۔',
    'modules_eyebrow': 'فیچرز',
    'modules_title': 'آپ کیا ٹریک کرنا چاہتے ہیں؟',
    'modules_subtitle':
        'آمدنی اور خرچ ہمیشہ آن۔ صرف ضروری چیزیں منتخب کریں۔',
    'features_title': 'فیچرز اور آمدنی کا انداز',
    'features_intro':
        'صرف وہ دکھائیں جو آپ استعمال کرتے ہیں۔ بند کرنے پر ہوم سے چھپ جاتا ہے — ڈیٹا محفوظ رہتا ہے۔',
    'income_rhythm': 'آمدنی کا انداز',
    'always_on': 'ہمیشہ آن',
    'income_expense': 'آمدنی اور خرچ',
    'optional_features': 'اختیاری فیچرز',
    'language_title': 'زبان',
    'language_intro':
        'انگریزی ڈیفالٹ ہے۔ علاقائی زبانوں کے لیے Noto Sans فونٹ۔',
    'cadence_daily': 'روزانہ',
    'cadence_weekly': 'ہفتہ وار',
    'cadence_monthly': 'ماہانہ',
    'cadence_daily_sub': 'روزانہ مزدوری یا یومیہ کمائی۔',
    'cadence_weekly_sub': 'ہفتے میں ایک بار ادائیگی۔',
    'cadence_monthly_sub': 'تنخواہ یا ماہانہ آمدنی۔',
    'purpose_group': 'مقصد گروپ (اختیاری)',
    'purpose_group_hint': 'جیسے گھر، بائیک، علاج',
    'purpose_group_help':
        'ایک ہی مقصد کے قرضے (مختلف لوگوں سے) ایک گروپ میں رکھیں۔',
  };

  static const _ar = <String, String>{
    'skip': 'تخطّي',
    'continue': 'متابعة',
    'available': 'المتاح',
    'income': 'الدخل',
    'outflow': 'المصروف',
    'this_month': 'هذا الشهر',
    'quick_add': 'إضافة سريعة',
    'quick_add_hint': 'اختر ما تريد تسجيله',
    'expense': 'مصروف',
    'add_record': 'إضافة سجل',
    'edit_record': 'تعديل السجل',
    'start_my_sphere': 'ابدأ My Sphere',
    'name_needed_title': 'الاسم مطلوب',
    'name_needed_body': 'أدخل اسمك الكامل، أو اضغط تخطّي.',
    'welcome_eyebrow': 'مرحبًا',
    'welcome_title': 'اجعل My Sphere خاصًا بك',
    'welcome_subtitle':
        'إعداد قصير — يمكنك التخطي في أي وقت. غيّره لاحقًا من الإعدادات.',
    'full_name': 'الاسم الكامل',
    'username': 'اسم المستخدم (اختياري)',
    'dob_eyebrow': 'عنك',
    'dob_title': 'تاريخ الميلاد',
    'dob_subtitle': 'اختياري. يساعد على تخصيص النصائح لاحقًا.',
    'cadence_eyebrow': 'الدخل',
    'cadence_title': 'كم مرة تتقاضى أجرك؟',
    'cadence_subtitle':
        'أجر يومي أو أسبوعي أو راتب شهري — نضبط التسميات وفق ذلك.',
    'modules_eyebrow': 'الميزات',
    'modules_title': 'ماذا تريد تتبّع؟',
    'modules_subtitle':
        'الدخل والمصروف دائمًا مفعّلان. فعّل ما تحتاجه فقط.',
    'features_title': 'الميزات وإيقاع الدخل',
    'features_intro':
        'اعرض ما تستخدمه فقط. إيقاف ميزة يخفيها من الصفحة الرئيسية — بياناتك تبقى آمنة.',
    'income_rhythm': 'إيقاع الدخل',
    'always_on': 'دائمًا مفعّل',
    'income_expense': 'دخل ومصروف',
    'optional_features': 'ميزات اختيارية',
    'language_title': 'اللغة',
    'language_intro':
        'الإنجليزية افتراضيًا. اللغات الإقليمية تستخدم خط Noto Sans.',
    'cadence_daily': 'يومي',
    'cadence_weekly': 'أسبوعي',
    'cadence_monthly': 'شهري',
    'cadence_daily_sub': 'أجر يومي أو كسب يوم بيوم.',
    'cadence_weekly_sub': 'دفع مرة في الأسبوع.',
    'cadence_monthly_sub': 'راتب أو دخل شهري.',
    'purpose_group': 'مجموعة الغرض (اختياري)',
    'purpose_group_hint': 'مثل منزل، دراجة، علاج',
    'purpose_group_help':
        'اجمع القروض لنفس الغرض من أشخاص مختلفين للتخطيط لاحقًا.',
  };

  static const _tables = <String, Map<String, String>>{
    'en': _en,
    'hi': _hi,
    'te': _te,
    'bn': _bn,
    'ur': _ur,
    'ar': _ar,
  };
}

final appCopyProvider = Provider<AppCopy>((ref) {
  return AppCopy(ref.watch(appLocaleProvider).code);
});
