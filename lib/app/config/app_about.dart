/// Why the app exists, what it does and does not do, and who made it.
/// Shown on the About screen, the Developer screen and Settings.
/// Labels are English; explanations are Roman Urdu (spec §2).
///
/// Every sentence here is a promise about the code. If the code changes
/// (a new network call, a new SDK), change this file in the same commit.
library;

/// One point of the app's promise / disclaimer: an English [label], a short
/// Roman Urdu [title] and the Roman Urdu [body].
class AboutPoint {
  const AboutPoint(this.label, this.title, this.body);
  final String label;
  final String title;
  final String body;
}

/// One thing the app gathers in one place, and where it comes from.
class AboutSource {
  const AboutSource(this.label, this.title, this.from);
  final String label;
  final String title;
  final String from;
}

abstract final class AppAbout {
  static const missionLabel = 'Why this app';
  static const missionTitle = 'Phone ki saari sarkari maloomat, ek jagah.';
  static const mission =
      'Approved Hai? is liye banayi gayi hai ke phone khareedne ya bechne se pehle aap ko PTA status, '
      'WeBOC duty, tax slabs aur registration ka tareeqa — jo sab public government maloomat hai — '
      'alag alag websites par dhoondna na pare. Sab ek jagah, aasan zuban mein, aap ki madad ke liye.';

  /// What is gathered in one place.
  static const sources = [
    AboutSource('PTA status', 'Phone approved hai ya block?', 'PTA DIRBS (dirbs.pta.gov.pk)'),
    AboutSource('Customs duty', 'Is phone par kitni duty bani?', 'Pakistan Customs WeBOC (weboc.gov.pk)'),
    AboutSource('Tax slabs', 'Mobile tax ka andaza', 'FBR / PTA ke public slabs'),
    AboutSource('Guidance', 'Registration ka tareeqa, step by step', 'Official process, aasan zuban mein'),
  ];

  /// The disclaimer, point by point. Keep every claim here true to the code.
  static const points = [
    AboutPoint(
      'Independent',
      'Sarkari app nahi',
      'Approved Hai? ek private, independent app hai. Iska PTA, FBR, Pakistan Customs ya kisi bhi '
          'government idaray se koi talluq nahi, aur yeh unki taraf se baat nahi karti.',
    ),
    AboutPoint(
      'Official pages only',
      'Sirf public official pages',
      'App sirf wohi official public pages kholti aur parhti hai jo koi bhi shakhs apne browser mein '
          'khol sakta hai — DIRBS aur WeBOC — aur sirf tab jab aap khud check karein. DIRBS ka captcha '
          'bhi aap khud hal karte hain.',
    ),
    AboutPoint(
      'No fake data',
      'Koi farzi result nahi',
      'Jo jawab official site deti hai, wohi dikhaya jata hai. App koi phone register, approve ya block '
          'nahi karti, aur kabhi aap se paise ya OTP nahi maangti. Koi scam nahi.',
    ),
    AboutPoint(
      'Estimates',
      'Tax sirf andaza hai',
      'Tax ke amounts public slabs aur dollar rate se nikalay gaye andazay hain. Payment se pehle final '
          'amount hamesha official source par confirm karein.',
    ),
    AboutPoint(
      'No servers',
      'Hamara koi server nahi',
      'Na koi account, na login. Internet sirf in kaamon ke liye: aap ka DIRBS/WeBOC check, naye tax '
          'slabs ki public file, dollar rate, aur news ki public RSS feeds.',
    ),
    AboutPoint(
      'Private',
      'Aap ka data, aap ke phone par',
      'History aur IMEI sirf aap ke phone par save hote hain. IMEI sirf DIRBS aur WeBOC ko jaata hai, '
          'aur sirf jab aap check karein. Koi tracking, analytics ya ads nahi.',
    ),
    AboutPoint(
      'Trademarks',
      'Naam aur logo',
      'PTA, FBR, DIRBS, WeBOC aur phone brands ke naam unke maalikon ke hain; yahan sirf pehchan ke '
          'liye likhe gaye hain.',
    ),
  ];

  /// Quick facts shown as a strip; each is backed by a point above.
  static const facts = ['No ads', 'No tracking', 'No account', 'Free'];

  static const lastUpdated = 'December 2026';
}

/// The person behind the app. Contact details are public on purpose.
abstract final class AppDeveloper {
  static const name = 'Umair Hashmi';
  static const firstName = 'Umair';
  static const lastName = 'Hashmi';
  static const initials = 'UH';
  static const credit = 'Designed & developed by';
  static const role = 'Mobile app designer & developer';
  static const pitch =
      'Main aisi apps banata hoon jo dekhne mein premium hon aur chalane mein aasan — '
      'design se le kar App Store aur Play Store tak.';

  /// What he did on this app — all of it.
  static const thisApp = [
    ('Design', 'Har screen, icon aur animation'),
    ('Code', 'Flutter — iOS aur Android'),
    ('Brand', 'Naam, Billo aur rang'),
  ];

  /// What he builds.
  static const craft = ['Flutter apps', 'iOS & Android', 'UI / UX design', 'Motion design', 'App branding'];

  static const email = 'iam.umairimran@gmail.com';
  static const phoneDisplay = '0318 4431218';
  static const whatsappIntl = '923184431218';
  static const linkedinHandle = 'umair-hashmi';
  static const instagramHandle = 'iam_umairhashmi';

  static const linkedinUrl = 'https://www.linkedin.com/in/umair-hashmi/';
  static const instagramUrl = 'https://www.instagram.com/iam_umairhashmi/';
  static String get whatsappUrl =>
      'https://wa.me/$whatsappIntl?text=${Uri.encodeComponent('Assalam o Alaikum Umair! Approved Hai? app dekhi — ek app ke baare mein baat karni hai.')}';
  static String get emailUrl => 'mailto:$email?subject=${Uri.encodeComponent('App project — via Approved Hai?')}';

  /// Plain-text card for "copy contact".
  static String get vcardText =>
      '$name\n$role\nWhatsApp: $phoneDisplay\nEmail: $email\nLinkedIn: $linkedinUrl\nInstagram: $instagramUrl';
}
