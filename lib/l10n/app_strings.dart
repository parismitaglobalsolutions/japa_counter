/// Translation table. One key, one map of `{ langCode -> translation }`.
/// Read in widgets via `tr('your_key')` from `locale_service.dart`.
///
/// This template ships with translations for the PLATFORM strings only
/// (maintenance, rate-the-app, share, notifications, language picker).
/// Add app-specific strings as you build features — keep all four
/// translations side-by-side here so a future reader sees the full
/// surface in one file.
///
/// To add a new language:
///   1. Add the code to `LocaleService.supported`.
///   2. Add a label in `LocaleService.labelFor`.
///   3. Fill in every key below. Missing entries silently fall back to
///      English.
const Map<String, Map<String, String>> kStrings = {
  // ── Common ──────────────────────────────────────────────────────────────
  'app_name': {
    'en': 'Japa Counter',
    'hi': 'जप काउंटर',
    'gu': 'જપ કાઉન્ટર',
    'as': 'জপ কাউণ্টাৰ',
  },
  'cancel': {
    'en': 'Cancel',
    'hi': 'रद्द करें',
    'gu': 'રદ કરો',
    'as': 'বাতিল কৰক',
  },
  'ok': {
    'en': 'OK',
    'hi': 'ठीक है',
    'gu': 'બરાબર',
    'as': 'ঠিক আছে',
  },
  'not_now': {
    'en': 'Not now',
    'hi': 'अभी नहीं',
    'gu': 'અત્યારે નહીં',
    'as': 'এতিয়া নহয়',
  },
  'open_settings': {
    'en': 'Open Settings',
    'hi': 'सेटिंग्स खोलें',
    'gu': 'સેટિંગ્સ ખોલો',
    'as': 'ছেটিংছ খোলক',
  },
  'try_again': {
    'en': 'Try Again',
    'hi': 'फिर से कोशिश करें',
    'gu': 'ફરી પ્રયાસ કરો',
    'as': 'পুনৰ চেষ্টা কৰক',
  },

  // ── Maintenance screen ──────────────────────────────────────────────────
  'maintenance_title': {
    'en': "We'll be back shortly",
    'hi': 'हम जल्द ही वापस आते हैं',
    'gu': 'અમે ટૂંક સમયમાં પાછા આવીશું',
    'as': 'আমি অলপ পিছতে উভতি আহিম',
  },
  'maintenance_body_default': {
    'en':
        'We are making the app better. Please try again in a few minutes — thank you!',
    'hi':
        'हम ऐप को और बेहतर बना रहे हैं। कृपया कुछ मिनट बाद फिर से कोशिश करें — धन्यवाद!',
    'gu':
        'અમે એપને વધુ સારી બનાવી રહ્યા છીએ. કૃપા કરી થોડી મિનિટોમાં ફરી પ્રયાસ કરો — આભાર!',
    'as':
        'আমি এপটো উন্নত কৰি আছোঁ। অনুগ্ৰহ কৰি কেইটামান মিনিটৰ পিছত পুনৰ চেষ্টা কৰক — ধন্যবাদ!',
  },
  'maintenance_checking': {
    'en': 'Checking…',
    'hi': 'जाँच रहे हैं…',
    'gu': 'તપાસી રહ્યા છીએ…',
    'as': 'পৰীক্ষা কৰি আছোঁ…',
  },

  // ── Rate the app ────────────────────────────────────────────────────────
  'rate_title': {
    'en': 'Enjoying the app?',
    'hi': 'क्या आपको ऐप पसंद आ रहा है?',
    'gu': 'એપ ગમે છે?',
    'as': 'এপটো ভাল লাগিছে নেকি?',
  },
  'rate_body': {
    'en':
        'If yes, please rate us on the Play Store — it helps us make the app even better.',
    'hi':
        'अगर हाँ, तो कृपया प्ले स्टोर पर हमें रेटिंग दें — इससे हमें ऐप को और बेहतर बनाने में मदद मिलती है।',
    'gu':
        'જો હા, તો કૃપા કરી પ્લે સ્ટોર પર અમને રેટિંગ આપો — એ અમને એપ વધુ સારી બનાવવામાં મદદ કરે છે.',
    'as':
        'যদি হয়, অনুগ্ৰহ কৰি প্লে ষ্টোৰত আমাক ৰে’টিং দিয়ক — ই এপটো অধিক উন্নত কৰাত সহায় কৰিব।',
  },
  'rate_now': {
    'en': 'Rate Now',
    'hi': 'अभी रेट करें',
    'gu': 'હમણાં રેટ કરો',
    'as': 'এতিয়া ৰে’টিং দিয়ক',
  },
  'rate_later': {
    'en': 'Maybe later',
    'hi': 'बाद में शायद',
    'gu': 'કદાચ પછી',
    'as': 'পিছত হ’লেও হ’ব',
  },

  // ── Share the app ───────────────────────────────────────────────────────
  'share_app': {
    'en': 'Share App',
    'hi': 'ऐप शेयर करें',
    'gu': 'એપ શેર કરો',
    'as': 'এপ শ্বেয়াৰ কৰক',
  },
  'share_app_text': {
    'en':
        '🙏 Om! I do my daily japa with the Japa Counter app — a beautiful digital mala of 108 beads with god photos, shlokas and daily mala tracking. Join me on this devotional journey, download free:',
    'hi':
        '🙏 ॐ! मैं जप काउंटर ऐप से रोज़ जप करता/करती हूँ — 108 मनकों की सुंदर डिजिटल माला, भगवान के दर्शन, श्लोक और रोज़ की माला गिनती के साथ। आप भी इस भक्ति यात्रा से जुड़ें, मुफ्त डाउनलोड करें:',
    'gu':
        '🙏 ૐ! હું જપ કાઉન્ટર એપથી રોજ જપ કરું છું — 108 મણકાની સુંદર ડિજિટલ માળા, ભગવાનના દર્શન, શ્લોક અને રોજની માળા ગણતરી સાથે. તમે પણ આ ભક્તિ યાત્રામાં જોડાઓ, મફત ડાઉનલોડ કરો:',
  },
  'share_app_subject': {
    'en': 'Japa Counter',
    'hi': 'जप काउंटर',
    'gu': 'જપ કાઉન્ટર',
    'as': 'জপ কাউণ্টাৰ',
  },

  // ── Notifications opt-in ────────────────────────────────────────────────
  'notif_title': {
    'en': '🔔 Stay updated',
    'hi': '🔔 अपडेट पाते रहें',
    'gu': '🔔 અપડેટ મેળવતા રહો',
    'as': '🔔 আপডেট পাই থাকক',
  },
  'notif_body': {
    'en':
        'Get a gentle reminder so you never miss what the app has to offer.',
    'hi':
        'एक हल्का सा रिमाइंडर पाएँ ताकि ऐप जो भी दे, आप उससे कभी छूट न जाएँ।',
    'gu':
        'એક હળવી રિમાઇન્ડર મેળવો જેથી એપ જે કંઈ આપે તે તમે ક્યારેય ચૂકશો નહીં.',
    'as':
        'এটা মৃদু সোঁৱৰণী পাওক যাতে এপটোৱে আগবঢ়োৱা একোৱেই আপুনি হেৰুৱাব নালাগে।',
  },
  'daily_reminder_title': {
    'en': '🕉️ Time for Japa',
    'hi': '🕉️ जप का समय हो गया',
    'gu': '🕉️ જપનો સમય થયો',
    'as': '🕉️ জপৰ সময় হ\'ল',
  },
  'daily_reminder_body': {
    'en': 'Start your day with 108 beads of devotion — your mala is waiting.',
    'hi': 'अपने दिन की शुरुआत 108 मनकों की भक्ति से करें — आपकी माला इंतज़ार कर रही है।',
    'gu': 'તમારા દિવસની શરૂઆત 108 મણકાની ભક્તિથી કરો — તમારી માળા રાહ જુએ છે.',
    'as': 'আপোনাৰ দিনটো ১০৮ টা পুঁথিৰ ভক্তিৰে আৰম্ভ কৰক — আপোনাৰ মালা অপেক্ষা কৰি আছে।',
  },
  'continue_label': {
    'en': 'Continue',
    'hi': 'जारी रखें',
    'gu': 'ચાલુ રાખો',
    'as': 'অব্যাহত ৰাখক',
  },
  'daily_reminder_toggle': {
    'en': 'Daily reminder',
    'hi': 'रोज़ का रिमाइंडर',
    'gu': 'દરરોજ રિમાઇન્ડર',
    'as': 'দৈনিক সোঁৱৰণী',
  },
  'notifications_off_message': {
    'en': "Notifications are off, so you won't get reminders or updates from the app.",
    'hi': 'नोटिफिकेशन बंद हैं, इसलिए आपको ऐप से रिमाइंडर या अपडेट नहीं मिलेंगे।',
    'gu': 'નોટિફિકેશન બંધ છે, તેથી તમને એપમાંથી રિમાઇન્ડર કે અપડેટ નહીં મળે.',
    'as': 'জাননী বন্ধ আছে, সেয়েহে আপুনি এপৰ পৰা সোঁৱৰণী বা আপডেট নাপাব।',
  },
  'notifications_off_action': {
    'en': 'Tap Settings, then allow notifications for this app.',
    'hi': 'सेटिंग्स पर टैप करें, फिर इस ऐप के लिए नोटिफिकेशन की अनुमति दें।',
    'gu': 'સેટિંગ્સ પર ટૅપ કરો, પછી આ એપ માટે નોટિફિકેશનની મંજૂરી આપો.',
    'as': 'ছেটিংছত টেপ কৰক, তাৰ পিছত এই এপৰ বাবে জাননীৰ অনুমতি দিয়ক।',
  },
  'usage_reminder_title_1': {
    'en': 'Your mala is waiting',
    'hi': 'आपकी माला इंतज़ार में है',
    'gu': 'તમારી માળા રાહ જુએ છે',
    'as': 'আপোনাৰ মালা অপেক্ষা কৰি আছে',
  },
  'usage_reminder_body_1': {
    'en': 'Pick up where you left off — even a few beads count.',
    'hi': 'जहाँ से छोड़ा था वहीं से जारी रखें — कुछ मनके भी मायने रखते हैं।',
    'gu': 'જ્યાં છોડ્યું હતું ત્યાંથી ચાલુ રાખો — થોડા મણકા પણ મહત્વના છે.',
    'as': 'যত দূৰলৈকে এৰিছিল তাৰ পৰাই আৰম্ভ কৰক — কেইটামান পুঁথিও গুৰুত্বপূৰ্ণ।',
  },
  'usage_reminder_title_2': {
    'en': 'A quiet moment today?',
    'hi': 'आज एक शांत पल?',
    'gu': 'આજે એક શાંત ક્ષણ?',
    'as': 'আজি এটা শান্ত মুহূৰ্ত?',
  },
  'usage_reminder_body_2': {
    'en': "108 beads, one breath at a time — whenever you're ready.",
    'hi': '108 मनके, एक-एक साँस के साथ — जब भी आप तैयार हों।',
    'gu': '108 મણકા, એક-એક શ્વાસ સાથે — જ્યારે પણ તમે તૈયાર હો.',
    'as': '১০৮ টা পুঁথি, এটা এটা উশাহৰ সৈতে — যেতিয়াই আপুনি সাজু হয়।',
  },
  'usage_reminder_title_3': {
    'en': 'Come back to your japa',
    'hi': 'अपने जप पर वापस आएँ',
    'gu': 'તમારા જપ પર પાછા આવો',
    'as': 'আপোনাৰ জপলৈ ঘূৰি আহক',
  },
  'usage_reminder_body_3': {
    'en': 'Your practice is still here, whenever you want to return.',
    'hi': 'आपका अभ्यास अभी भी यहीं है, जब चाहें लौट आएँ।',
    'gu': 'તમારો અભ્યાસ હજુ પણ અહીં છે, જ્યારે ઈચ્છો ત્યારે પાછા આવો.',
    'as': 'আপোনাৰ অভ্যাস এতিয়াও ইয়াতে আছে, যেতিয়াই ইচ্ছা কৰে ঘূৰি আহক।',
  },

  // ── Language picker ─────────────────────────────────────────────────────
  'language': {
    'en': 'Language',
    'hi': 'भाषा',
    'gu': 'ભાષા',
    'as': 'ভাষা',
  },

  // ── Loaders ─────────────────────────────────────────────────────────────
  'loading': {
    'en': 'Loading…',
    'hi': 'लोड हो रहा है…',
    'gu': 'લોડ થઈ રહ્યું છે…',
    'as': 'লোড কৰি আছোঁ…',
  },

  // ── God select screen ──────────────────────────────────────────────────
  'god_select_title': {
    'en': 'Choose your deity',
    'hi': 'अपने इष्ट देव चुनें',
    'gu': 'તમારા ઇષ્ટ દેવ પસંદ કરો',
    'as': 'আপোনাৰ ইষ্টদেৱতা বাছনি কৰক',
  },
  'god_select_subtitle': {
    'en': 'Tap a name to begin japa.',
    'hi': 'जप शुरू करने के लिए नाम पर टैप करें।',
    'gu': 'જપ શરૂ કરવા નામ પર ટૅપ કરો.',
    'as': 'জপ আৰম্ভ কৰিবলৈ নামত টিপক।',
  },

  // God names. Each is shown as a tile on the picker; also displayed at
  // the top of the counter screen as a soft reminder of who the practice
  // is for. Sanskrit roots transliterate cleanly across Indic scripts.
  'god_ganesh':    {'en': 'Ganesha',   'hi': 'गणेश',     'gu': 'ગણેશ',     'as': 'গণেশ'},
  'god_shiva':     {'en': 'Shiva',     'hi': 'शिव',      'gu': 'શિવ',      'as': 'শিৱ'},
  'god_vishnu':    {'en': 'Vishnu',    'hi': 'विष्णु',    'gu': 'વિષ્ણુ',    'as': 'বিষ্ণু'},
  'god_krishna':   {'en': 'Krishna',   'hi': 'कृष्ण',     'gu': 'કૃષ્ણ',     'as': 'কৃষ্ণ'},
  'god_rama':      {'en': 'Rama',      'hi': 'राम',      'gu': 'રામ',      'as': 'ৰাম'},
  'god_hanuman':   {'en': 'Hanuman',   'hi': 'हनुमान',    'gu': 'હનુમાન',    'as': 'হনুমান'},
  'god_durga':     {'en': 'Durga',     'hi': 'दुर्गा',     'gu': 'દુર્ગા',     'as': 'দুৰ্গা'},
  'god_lakshmi':   {'en': 'Lakshmi',   'hi': 'लक्ष्मी',    'gu': 'લક્ષ્મી',    'as': 'লক্ষ্মী'},
  'god_saraswati': {'en': 'Saraswati', 'hi': 'सरस्वती',   'gu': 'સરસ્વતી',   'as': 'সৰস্বতী'},
  'god_kali':      {'en': 'Kali',      'hi': 'काली',      'gu': 'કાળી',      'as': 'কালী'},

  // ── Mala history + continue tile ───────────────────────────────────────
  'history_title': {
    'en': 'Mala History',
    'hi': 'माला इतिहास',
    'gu': 'માળા ઇતિહાસ',
  },
  'history_empty': {
    'en': 'No malas completed yet. Start your japa!',
    'hi': 'अभी तक कोई माला पूरी नहीं हुई। जप शुरू करें!',
    'gu': 'હજુ સુધી કોઈ માળા પૂર્ણ થઈ નથી. જપ શરૂ કરો!',
  },
  'today_label': {
    'en': 'Today',
    'hi': 'आज',
    'gu': 'આજે',
  },
  'malas_unit': {
    'en': 'malas',
    'hi': 'माला',
    'gu': 'માળા',
  },
  'continue_japa': {
    'en': 'Continue japa',
    'hi': 'जप जारी रखें',
    'gu': 'જપ ચાલુ રાખો',
  },

  // ── Shloka picker ───────────────────────────────────────────────────────
  'choose_shloka_title': {
    'en': 'Choose a Shloka',
    'hi': 'श्लोक चुनें',
    'gu': 'શ્લોક પસંદ કરો',
  },
  'choose_shloka_subtitle': {
    'en':
        'This deity has more than one shloka. Pick the one you would like to chant with — you can change it anytime.',
    'hi':
        'इस देवता के एक से अधिक श्लोक हैं। जिसके साथ जप करना चाहें उसे चुनें — आप इसे कभी भी बदल सकते हैं।',
    'gu':
        'આ દેવતાના એકથી વધુ શ્લોક છે. જેની સાથે જપ કરવો હોય તે પસંદ કરો — તમે તેને ગમે ત્યારે બદલી શકો છો.',
  },
  'confirm': {
    'en': 'Confirm',
    'hi': 'पुष्टि करें',
    'gu': 'પુષ્ટિ કરો',
  },
  'change_shloka': {
    'en': 'Change Shloka',
    'hi': 'श्लोक बदलें',
    'gu': 'શ્લોક બદલો',
  },
  'shloka_number': {
    'en': 'Shloka',
    'hi': 'श्लोक',
    'gu': 'શ્લોક',
  },

  // ── Counter settings menu ──────────────────────────────────────────────
  'settings': {
    'en': 'Settings',
    'hi': 'सेटिंग्स',
    'gu': 'સેટિંગ્સ',
  },
  'vibration': {
    'en': 'Vibration',
    'hi': 'कंपन',
    'gu': 'કંપન',
  },
  'vibration_strength': {
    'en': 'Vibration strength',
    'hi': 'कंपन तीव्रता',
    'gu': 'કંપન તીવ્રતા',
  },
  'hide_ads': {
    'en': 'Hide Ads',
    'hi': 'विज्ञापन छिपाएं',
    'gu': 'જાહેરાતો છુપાવો',
  },
  'completion_sound': {
    'en': 'Bell on 108',
    'hi': '108 पर घंटी',
    'gu': '108 પર ઘંટડી',
  },
  'sound_volume': {
    'en': 'Sound volume',
    'hi': 'ध्वनि तीव्रता',
    'gu': 'અવાજની તીવ્રતા',
  },
  'menu': {
    'en': 'Menu',
    'hi': 'मेनू',
    'gu': 'મેનુ',
  },
  'reset_daily_mala': {
    'en': 'Reset mala daily',
    'hi': 'हर दिन माला रीसेट करें',
    'gu': 'દરરોજ માળા રીસેટ કરો',
  },
  'reset_daily_on_explain': {
    'en':
        'Your bead count will start fresh at 0 each new day, no matter where you left off yesterday. Good for a clean daily practice goal.',
    'hi':
        'हर नए दिन आपकी माला की गिनती 0 से शुरू होगी, चाहे कल आप जहाँ भी रुके हों। रोज़ाना साफ़ अभ्यास लक्ष्य के लिए अच्छा है।',
    'gu':
        'દરેક નવા દિવસે તમારી માળાની ગણતરી 0 થી શરૂ થશે, ભલે ગઈકાલે તમે ગમે ત્યાં અટક્યા હો. રોજિંદા સ્વચ્છ અભ્યાસ લક્ષ્ય માટે સારું છે.',
  },
  'reset_daily_off_explain': {
    'en':
        'Your bead count will carry over across days and keep going from where you left off, until you complete a mala or reset manually.',
    'hi':
        'आपकी माला की गिनती दिनों में आगे बढ़ती रहेगी और जहाँ आपने छोड़ा था वहीं से जारी रहेगी, जब तक माला पूरी न हो या आप खुद रीसेट न करें।',
    'gu':
        'તમારી માળાની ગણતરી દિવસો સુધી ચાલુ રહેશે અને તમે જ્યાં છોડ્યું હતું ત્યાંથી ચાલુ રહેશે, જ્યાં સુધી માળા પૂર્ણ ન થાય અથવા તમે જાતે રીસેટ ન કરો.',
  },

  // ── God search ─────────────────────────────────────────────────────────
  'search_gods_hint': {
    'en': 'Search…',
    'hi': 'खोजें…',
    'gu': 'શોધો…',
  },

  // ── Request-your-god form ──────────────────────────────────────────────
  'request_god_tile': {
    'en': 'Suggest a Deity',
    'hi': 'भगवान का सुझाव दें',
    'gu': 'ભગવાનનું સૂચન કરો',
  },
  'request_god_title': {
    'en': 'Suggest a Deity',
    'hi': 'भगवान का सुझाव दें',
    'gu': 'ભગવાનનું સૂચન કરો',
  },
  'request_god_subtitle': {
    'en': 'Tell us which deity you would like — we will add it in a coming update.',
    'hi': 'हमें बताएं आप किन देव को चाहते हैं — हम आने वाले अपडेट में जोड़ेंगे।',
    'gu': 'અમને જણાવો તમે કયા દેવ ઇચ્છો છો — અમે આગામી અપડેટમાં ઉમેરીશું.',
    'as': 'আমাক জনাওক আপুনি কোন দেৱতা বিচাৰে — আমি অহা আপডেটত যোগ কৰিম।',
  },
  'request_god_name_hint': {
    'en': 'God / Goddess name',
    'hi': 'देवी-देवता का नाम',
    'gu': 'દેવ-દેવીનું નામ',
    'as': 'দেৱ-দেৱীৰ নাম',
  },
  'request_god_note_hint': {
    'en': 'Anything else? (optional)',
    'hi': 'कुछ और? (वैकल्पिक)',
    'gu': 'બીજું કંઈ? (વૈકલ્પિક)',
    'as': 'আৰু কিবা? (ঐচ্ছিক)',
  },
  'request_god_shloka_hint': {
    'en': 'Shloka of this God (optional)',
    'hi': 'इन भगवान का श्लोक (वैकल्पिक)',
    'gu': 'આ ભગવાનનો શ્લોક (વૈકલ્પિક)',
  },
  'attach_image': {
    'en': 'Attach image (optional)',
    'hi': 'फोटो जोड़ें (वैकल्पिक)',
    'gu': 'ફોટો ઉમેરો (વૈકલ્પિક)',
    'as': 'ফটো যোগ কৰক (ঐচ্ছিক)',
  },
  'change_image': {
    'en': 'Change image',
    'hi': 'फोटो बदलें',
    'gu': 'ફોટો બદલો',
    'as': 'ফটো সলনি কৰক',
  },
  'send_request': {
    'en': 'Send Request',
    'hi': 'अनुरोध भेजें',
    'gu': 'વિનંતી મોકલો',
    'as': 'অনুৰোধ পঠিয়াওক',
  },
  'request_email_error': {
    'en': 'No email app found. Please email us at:',
    'hi': 'ईमेल ऐप नहीं मिला। कृपया हमें ईमेल करें:',
    'gu': 'ઈમેલ એપ મળી નથી. કૃપા કરી અમને ઈમેલ કરો:',
    'as': "ইমেইল এপ পোৱা নগ'ল। অনুগ্ৰহ কৰি আমাক ইমেইল কৰক:",
  },

  // ── Counter screen ─────────────────────────────────────────────────────
  'counter_tap_hint': {
    'en': 'Tap or swipe down to count',
    'hi': 'गिनने के लिए टैप करें या नीचे स्वाइप करें',
    'gu': 'ગણવા માટે ટૅપ કરો અથવા નીચે સ્વાઇપ કરો',
    'as': 'গণিবলৈ টিপক বা তললৈ শ্বাইপ কৰক',
  },
  'counter_reset': {
    'en': 'Reset',
    'hi': 'रीसेट',
    'gu': 'રીસેટ',
    'as': 'ৰিছেট',
  },
  'counter_reset_confirm': {
    'en': 'Reset count to zero?',
    'hi': 'गिनती शून्य कर दें?',
    'gu': 'ગણતરી શૂન્ય કરવી?',
    'as': 'গণনা শূন্য কৰিবনে?',
  },
  'counter_malas_today': {
    'en': 'malas today',
    'hi': 'माला आज',
    'gu': 'માળા આજે',
    'as': 'মালা আজি',
  },
  'mala_complete': {
    'en': '🌸 Mala complete!',
    'hi': '🌸 माला पूरी!',
    'gu': '🌸 માળા પૂર્ણ!',
    'as': '🌸 মালা সম্পূৰ্ণ!',
  },

  // ── Mala style selector ────────────────────────────────────────────────
  'mala_style_label': {
    'en': 'Mala',
    'hi': 'माला',
    'gu': 'માળા',
    'as': 'মালা',
  },
  'mala_tulsi': {
    'en': 'Tulsi',
    'hi': 'तुलसी',
    'gu': 'તુલસી',
    'as': 'তুলসী',
  },
  'mala_rudraksha': {
    'en': 'Rudraksha',
    'hi': 'रुद्राक्ष',
    'gu': 'રુદ્રાક્ષ',
    'as': 'ৰুদ্ৰাক্ষ',
  },
};
