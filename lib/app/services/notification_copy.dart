import 'prayer_service.dart';

/// Who a line is written for.
enum NotifAudience { shopkeeper, user, everyone }

/// Bundled notification art. Android reads `drawable-nodpi/<drawable>.png`;
/// iOS attaches a copy of [asset].
enum NotifImage {
  scan('notif_big_scan'),
  tax('notif_big_tax'),
  safety('notif_big_safety'),
  lunch('notif_big_lunch'),
  alert('notif_big_alert'),
  news('notif_big_news'),
  namaz('notif_big_namaz'),
  jumma('notif_big_jumma');

  const NotifImage(this.drawable);
  final String drawable;
  String get asset => 'assets/data/$drawable.png';

  /// Devotional art: shown without Billo's face as the large icon.
  bool get devotional => this == namaz || this == jumma;

  /// Large icon (Billo's face) on every Android notification.
  static const largeIconDrawable = 'notif_large_billo';
}

/// Screens a notification can open. Literal paths so this file stays pure;
/// `test/unit/notify` checks they match `AppRoutes`.
abstract final class NotifRoutes {
  static const home = '/home';
  static const scan = '/scan';
  static const batch = '/batch';
  static const calculator = '/calculator';
  static const news = '/news';
  static const guide = '/guide';
  static const phones = '/phones';
  static const history = '/history';
  static const settings = '/settings';

  static const all = {home, scan, batch, calculator, news, guide, phones, history, settings};
}

/// One notification line in Billo's voice.
class NotifLine {
  const NotifLine(
    this.title,
    this.body, {
    this.route = NotifRoutes.home,
    this.audience = NotifAudience.everyone,
    this.image,
  });

  final String title;
  final String body;
  final String route;
  final NotifAudience audience;
  final NotifImage? image;
}

/// Everything Billo says in notifications. Friendly bazaar Roman Urdu for
/// fun lines; namaz lines stay respectful (no jokes, no sales).
abstract final class NotificationCopy {
  static const _s = NotifAudience.shopkeeper;
  static const _u = NotifAudience.user;

  static const fun = <NotifLine>[
    // ---- dukaandaar ------------------------------------------------------
    NotifLine(
      'Naya stock aaya? 📦',
      'Dukaan pe naya stock aaya? Har dabba scan karke tax ka hisaab saaf rakhein.',
      route: NotifRoutes.batch,
      audience: _s,
      image: NotifImage.scan,
    ),
    NotifLine(
      'Billo ka dukaan tip',
      'Customer ko phone dene se pehle IMEI check — 10 second, aur sar dard khatam.',
      audience: _s,
    ),
    NotifLine(
      'Batch scan zindabad',
      '10 dabbe, ek scan session. Billo ginti kar lega, aap chai pi lein. ☕',
      route: NotifRoutes.batch,
      audience: _s,
      image: NotifImage.scan,
    ),
    NotifLine(
      'Rate list update karni hai?',
      'Naye phone ka PTA tax pehle calculator pe dekh lein, phir rate lagayein.',
      route: NotifRoutes.calculator,
      audience: _s,
      image: NotifImage.tax,
    ),
    NotifLine(
      'Customer ne poocha "approved hai?"',
      'Jawab Billo dega — IMEI daalein, ek minute mein saaf baat.',
      audience: _s,
    ),
    NotifLine(
      'Share card bhejein',
      'Check ka result card customer ko WhatsApp karein — dukaan ka naam bhi us pe.',
      route: NotifRoutes.history,
      audience: _s,
    ),
    NotifLine(
      'Purana set khareedna hai?',
      'Dukaan ke liye used set lene se pehle check karein — blocked set ka nuksan aap ka.',
      audience: _s,
    ),
    NotifLine(
      'Shaam ka rush aane wala hai',
      'Rush se pehle pending dabbe scan kar lein. Billo tayyar hai. 🐾',
      route: NotifRoutes.batch,
      audience: _s,
    ),
    NotifLine(
      'Hisaab saaf, dil saaf',
      'Har phone ka tax pata ho to customer se behes nahi hoti. Calculator kholein.',
      route: NotifRoutes.calculator,
      audience: _s,
      image: NotifImage.tax,
    ),
    NotifLine(
      'Dabba khola, IMEI dekha?',
      'Dabbe wala IMEI aur phone wala IMEI same hona chahiye. *#06# daba ke match karein.',
      route: NotifRoutes.scan,
      audience: _s,
    ),
    NotifLine(
      'Billo ki dukaan diary',
      'Aaj kitne phone check kiye? History mein sab mehfooz hai.',
      route: NotifRoutes.history,
      audience: _s,
    ),
    NotifLine(
      'Tax slab badla to?',
      'Budget ke baad slabs badalte hain. Billo naye rates khud dhoondta hai — News dekhein.',
      route: NotifRoutes.news,
      audience: _s,
    ),
    NotifLine(
      'Bharosa = repeat customer',
      'Approved stamp dikhayein — customer khush, dukaan ka naam ooncha.',
      audience: _s,
    ),
    NotifLine(
      'Import wala maal?',
      'Bahar se aaye set ka PTA tax pehle se jod lein, warna munafa ud jayega.',
      route: NotifRoutes.calculator,
      audience: _s,
      image: NotifImage.tax,
    ),
    NotifLine(
      'Billo dukaan pe aa gaya 🐱',
      'Counter pe phone rakha hai? Ek scan, aur status haath mein.',
      route: NotifRoutes.scan,
      audience: _s,
      image: NotifImage.scan,
    ),
    NotifLine(
      'Sticker pe nahi, IMEI pe bharosa',
      'Box ka sticker kuch bhi keh de — IMEI check se pakki tasdeeq karein.',
      route: NotifRoutes.scan,
      audience: _s,
    ),
    NotifLine(
      'Hafte ka stock audit',
      'Mahine ke end se pehle sab dabbe ek dafa scan — koi blocked set na reh jaye.',
      route: NotifRoutes.batch,
      audience: _s,
    ),
    NotifLine(
      'Customer wapis aaya?',
      'Pichle mahine bika phone? History mein IMEI dhoondein, record saamne.',
      route: NotifRoutes.history,
      audience: _s,
    ),
    NotifLine(
      'Dukaan ka naam card pe',
      'Settings mein dukaan ka naam daalein — har share card pe aap ki pehchaan.',
      route: NotifRoutes.settings,
      audience: _s,
    ),
    NotifLine(
      'Wholesale deal? 🤝',
      '20 set ka lot? Pehle 2-3 random check kar lein, phir haath milayein.',
      route: NotifRoutes.batch,
      audience: _s,
    ),
    NotifLine('Customer line mein hai?', 'Billo tez hai — IMEI type karein ya scan, result foran.', audience: _s),
    NotifLine(
      'Non-compliant set ka khatra',
      'Aisa set bik gaya to customer wapis aayega. Pehle check, phir bech.',
      audience: _s,
    ),
    NotifLine(
      'Scam alert, dukaandaar! 🚨',
      'Walk-in seller sasta lot de raha hai? Har set check karein — blocked maal aap ke gale.',
      route: NotifRoutes.batch,
      audience: _s,
      image: NotifImage.alert,
    ),
    NotifLine(
      'Saamne wali dukaan se aage 🏁',
      'Customer ko approved card WhatsApp karein — aap ki dukaan pro lagegi.',
      route: NotifRoutes.history,
      audience: _s,
    ),
    NotifLine(
      'Dead stock check 📦',
      'Shelf pe pada set non-compliant to nahi? Aaj scan, kal ki tension khatam.',
      route: NotifRoutes.batch,
      audience: _s,
      image: NotifImage.scan,
    ),
    NotifLine(
      'Munafa ya nuksan? 💸',
      'Tax pehle jodein, rate baad mein lagayein. Calculator 5 second ka kaam.',
      route: NotifRoutes.calculator,
      audience: _s,
      image: NotifImage.tax,
    ),
    NotifLine(
      'Insta pe post lagani hai? 📸',
      'Approved stamp wala card share karein — customer ko bharosa, aap ko sale.',
      route: NotifRoutes.history,
      audience: _s,
    ),
    NotifLine(
      'Taaza tax khabar 📰',
      'Slab ya duty badli? Billo ne khabrein ek jagah rakhi hain — rate list update karein.',
      route: NotifRoutes.news,
      audience: _s,
      image: NotifImage.news,
    ),
    NotifLine(
      'Rush hour mode 🏃',
      'Batch scan kholein — dabbe ek ek karke, ginti Billo ki. Customer intezar nahi karega.',
      route: NotifRoutes.batch,
      audience: _s,
    ),

    // ---- aam user --------------------------------------------------------
    NotifLine(
      'Billo ne naya phone dekha 👀',
      'Approved hai ya nahi? IMEI daal ke ek minute mein pata karein.',
      audience: _u,
    ),
    NotifLine(
      'OLX pe deal pakki?',
      'Paise dene se pehle IMEI check zaroor — blocked phone ka koi ilaaj nahi.',
      audience: _u,
      image: NotifImage.safety,
    ),
    NotifLine(
      '*#06# ka jaadu',
      'Kisi bhi phone pe *#06# dial karein — IMEI saamne. Phir Billo ko dikhayein.',
      audience: _u,
    ),
    NotifLine(
      'Dubai se phone mangwa rahe?',
      'Pehle PTA tax dekh lein — kahin phone se mehnga tax na pad jaye. 😅',
      route: NotifRoutes.calculator,
      audience: _u,
      image: NotifImage.tax,
    ),
    NotifLine(
      'Second hand, first class check',
      'Used phone: IMEI, box ka IMEI aur PTA status — teeno match hon.',
      route: NotifRoutes.guide,
      audience: _u,
      image: NotifImage.safety,
    ),
    NotifLine(
      'PTA ka 60 din wala rule',
      'Bahar se laya phone 60 din mein register na hua to band. Guide mein poori baat.',
      route: NotifRoutes.guide,
      audience: _u,
    ),
    NotifLine(
      'Billo ka sawal 🤔',
      'Aap ke phone ka tax kitna hoga? Andaza lagayein, phir calculator se match karein!',
      route: NotifRoutes.calculator,
      audience: _u,
    ),
    NotifLine(
      'Seller jaldi mein hai?',
      '"Bhai jaldi karo" wala seller = pehle IMEI check. Billo ki pakki salah.',
      audience: _u,
      image: NotifImage.safety,
    ),
    NotifLine(
      'Naye phones, naye rates',
      'Kaunsa phone kitne ka, tax kitna — Phones tab mein sab ek jagah.',
      route: NotifRoutes.phones,
      audience: _u,
    ),
    NotifLine(
      'Box aur phone ka IMEI alag?',
      'Mismatch matlab gadbad. Khareedne se pehle dono check karein.',
      route: NotifRoutes.scan,
      audience: _u,
    ),
    NotifLine('Tohfe mein phone? 🎁', 'Dene se pehle check — "approved" wala tohfa hi asli tohfa hai.', audience: _u),
    NotifLine(
      'Screenshot se IMEI',
      'Seller ne IMEI ki screenshot bheji? Billo photo se bhi parh leta hai.',
      route: NotifRoutes.scan,
      audience: _u,
      image: NotifImage.scan,
    ),
    NotifLine(
      'Dual SIM, double check',
      'Dual SIM phone ke dono IMEI check karein — ek bhi blocked to masla.',
      audience: _u,
    ),
    NotifLine(
      'Billo ka fun fact 🐾',
      'IMEI 15 digit ka hota hai — aur aakhri digit baaki 14 ka checksum hai!',
      route: NotifRoutes.guide,
      audience: _u,
    ),
    NotifLine(
      'Cash on delivery phone?',
      'Rider ke saamne dabba khol ke IMEI check karein — phir payment.',
      route: NotifRoutes.scan,
      audience: _u,
      image: NotifImage.safety,
    ),
    NotifLine(
      'Tax bachane ka shortcut?',
      'Koi shortcut nahi 😄 — lekin pehle se pata ho to budget theek rehta hai.',
      route: NotifRoutes.calculator,
      audience: _u,
    ),
    NotifLine(
      'Purana phone bechna hai?',
      'Buyer ko approved status ka card bhejein — deal jaldi pakki. 💪',
      audience: _u,
    ),
    NotifLine('Billo bore ho raha hai 😿', 'Kaafi din se koi phone check nahi kiya. Ek IMEI de dein?', audience: _u),
    NotifLine(
      'Shart laga lein? 😄',
      'Dost ke phone ka IMEI check karein — approved ya blocked, kaun jeeta?',
      audience: _u,
    ),
    NotifLine(
      'Sasta iPhone = 🚩',
      'Bohot sasta laga? Pehle PTA status, phir dil. Billo ki suniye.',
      audience: _u,
      image: NotifImage.safety,
    ),
    NotifLine(
      'PSID kya hota hai?',
      'Tax jama karne ka challan number. Guide mein step by step samjhein.',
      route: NotifRoutes.guide,
      audience: _u,
    ),
    NotifLine(
      'Apne checks yaad hain?',
      'Jo phone check kiye, sab History mein mehfooz — IMEI bhi, status bhi.',
      route: NotifRoutes.history,
      audience: _u,
    ),
    NotifLine(
      'Dollar upar, tax upar?',
      'PTA tax dollar rate se judta hai. Aaj ka andaza calculator pe.',
      route: NotifRoutes.calculator,
      audience: _u,
      image: NotifImage.tax,
    ),
    NotifLine('Weekend pe phone shopping?', 'Market jaane se pehle Billo ko saath le jayein. 🐱', audience: _u),
    NotifLine(
      'Scam alert! 🚨',
      'OLX pe "box pack" iPhone aadhi qeemat pe? Pehle IMEI — warna paisa bhi gaya, phone bhi.',
      route: NotifRoutes.scan,
      audience: _u,
      image: NotifImage.alert,
    ),
    NotifLine(
      '"Bhai PTA approved hai" 🤨',
      'Bhai pe bharosa, IMEI pe yaqeen. 10 second mein khud dekh lein.',
      route: NotifRoutes.scan,
      audience: _u,
    ),
    NotifLine(
      'Deal ya trap? 🕵️',
      'Bohot sasta, seller jaldi mein, box gayab = 3 red flags. Billo se poochein.',
      audience: _u,
      image: NotifImage.alert,
    ),
    NotifLine(
      'POV: aap smart buyer hain 😌',
      'Seller: "bilkul approved hai bhai." Aap: *chupke se IMEI check*.',
      route: NotifRoutes.scan,
      audience: _u,
    ),
    NotifLine(
      'Asli sigma move 😎',
      'Deal se pehle IMEI check. Baaki sab sirf baatein hain.',
      route: NotifRoutes.scan,
      audience: _u,
    ),
    NotifLine(
      'Dost ko bachayein 🛟',
      'Dost naya phone le raha hai? Billo ka bataein — ek check, poori tension khatam.',
      audience: _u,
    ),
    NotifLine(
      'Naya launch aaya 🔥',
      'Naye phone ka rate aur tax ek saath — Phones tab mein sab tayyar.',
      route: NotifRoutes.phones,
      audience: _u,
      image: NotifImage.news,
    ),
    NotifLine(
      'Billo ki gossip 👂',
      'Suna hai log bina check kiye phone le rahe hain. Aap aisi galti nahi karenge na? 😏',
      audience: _u,
    ),

    // ---- sab ke liye -----------------------------------------------------
    NotifLine('Billo duty pe hai 🫡', 'Koi bhi phone, koi bhi waqt — IMEI do, sach lo.'),
    NotifLine('Chai break? ☕', 'Chai ke saath ek IMEI check ho jaye? Billo ka treat.'),
    NotifLine(
      'Billo ki detective diary 🔍',
      'Aaj ka case: kaunsa phone approved, kaunsa nahi? Aap batayein.',
      route: NotifRoutes.scan,
    ),
    NotifLine(
      'Scanner tayyar hai',
      'Camera kholein, dabbe ka barcode dikhayein — Billo IMEI khud parh lega.',
      route: NotifRoutes.scan,
      image: NotifImage.scan,
    ),
    NotifLine('Ek minute, ek check', 'Itna hi waqt lagta hai — aur buri deal se bachat hamesha.'),
    NotifLine('PTA khabar', 'Tax ya registration mein kuch naya? News tab mein dekhein. 📰', route: NotifRoutes.news),
    NotifLine('Billo ki dua 🐾', 'Aap ka har phone approved ho, har deal khari ho.'),
    NotifLine(
      'Kya aap jaante hain?',
      'Registered phone pe har network ki SIM chalti hai — blocked pe koi nahi.',
      route: NotifRoutes.guide,
    ),
    NotifLine(
      'Taaza khabar 📰',
      'PTA, tax aur naye launches — Billo ne sab ek jagah rakh diya hai.',
      route: NotifRoutes.news,
      image: NotifImage.news,
    ),
    NotifLine(
      'Billo ka challenge 🏆',
      'Aaj 3 phone check karein — apna, ghar walon ka, dost ka. Kaun approved nikla?',
      route: NotifRoutes.scan,
      image: NotifImage.scan,
    ),
    NotifLine(
      'Ghar ka phone check kiya? 🏠',
      'Ammi abbu ka phone bhi PTA approved hai? Ek nazar Billo ke saath.',
      route: NotifRoutes.scan,
    ),
  ];

  /// Friday morning greeting, sent in place of one daily line. Respectful:
  /// no jokes, no sales.
  static const jumma = <NotifLine>[
    NotifLine(
      'Jumma Mubarak 🤲',
      'Aap aur aap ke ghar walon ko Jumma Mubarak. Dua mein yaad rakhein.',
      image: NotifImage.jumma,
    ),
    NotifLine('Jumma Mubarak ✨', 'Surah Kahf, durood aur dua — aaj ka din barkat wala hai.', image: NotifImage.jumma),
    NotifLine(
      'Jumma ka din 🕌',
      'Ghusl, saaf kapre aur waqt pe masjid. Allah qubool farmaye. Jumma Mubarak!',
      image: NotifImage.jumma,
    ),
  ];

  static const lunch = <NotifLine>[
    NotifLine(
      'Dopahar ka khana 🍛',
      'Billo ka pet bol raha hai — aap bhi khana kha lein. Phone thori der intezar kar lega.',
      image: NotifImage.lunch,
    ),
    NotifLine(
      'Lunch break! 🍽️',
      'Dukaan 20 minute aap ke bina chal jayegi. Pehle khana, phir kaam.',
      image: NotifImage.lunch,
    ),
    NotifLine('Roti thandi ho rahi hai 🫓', 'Billo ne yaad dilaya: dopahar ka khana time pe — sehat pehle.'),
    NotifLine(
      'Khana khaya? 🍛',
      'Biryani ho ya daal chawal — pehle khana. Billo apni machhli kha raha hai. 🐟',
      image: NotifImage.lunch,
    ),
    NotifLine('Thora aaram 😌', 'Khana kha ke paani piyein. Baad mein phone check aaram se.'),
    NotifLine('Dopahar ho gayi!', 'Screen se nazar hatayein, khana kha lein. Billo yahin hai.'),
    NotifLine(
      'Biryani alert 🚨🍛',
      'Ye notification nahi, dawat hai. Khana kha lein — Billo ki machhli bhi tayyar. 🐟',
      image: NotifImage.lunch,
    ),
    NotifLine('Pet mein chuhe? 🐭', 'Chuhe Billo pakad lega — aap bas khana kha lein. 😼'),
    NotifLine(
      'Lunch skip? Bilkul nahi ❌',
      'Kaam chalta rahega, sehat nahi. 20 minute ka break, abhi.',
      image: NotifImage.lunch,
    ),
  ];

  /// Respectful reminder at the start of a prayer time.
  static NotifLine namaz(Prayer prayer, DateTime localDate, String city, String time) {
    final name = prayer.labelOn(localDate);
    final title = '$name ka waqt · $time';
    if (name == "Jumu'ah") {
      return NotifLine(
        title,
        "Jumu'ah ka waqt ho gaya hai ($city). Masjid ki taraf — phone baad mein. 🤲",
        image: NotifImage.jumma,
      );
    }
    final bodies = prayer == Prayer.fajr
        ? const [
            'Fajr ka waqt ho gaya hai. Namaz neend se behtar hai. 🤲',
            'Fajr ka waqt shuru ho gaya hai. Din ki shuruat namaz se. 🤲',
          ]
        : [
            '$name ka waqt ho gaya hai. Namaz ka waqt — phone baad mein. 🤲',
            '$name ka waqt shuru ho gaya hai. Thori der sab rok kar namaz ada kar lein. 🤲',
            '$name ka waqt ho gaya hai ($city). Allah qubool farmaye. 🤲',
          ];
    final day = DateTime.utc(localDate.year, localDate.month, localDate.day).millisecondsSinceEpoch ~/ 86400000;
    return NotifLine(
      title,
      bodies[(day + prayer.index) % bodies.length],
      route: NotifRoutes.home,
      image: NotifImage.namaz,
    );
  }
}
