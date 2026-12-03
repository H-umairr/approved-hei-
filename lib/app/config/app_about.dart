/// Why the app exists, what it does and does not do, and who made it.
/// Shown on the About screen, the Developer screen and (Plan 5) Settings.
/// Labels are English; explanations are Roman Urdu (spec §2).
library;

/// One point of the app's promise / disclaimer.
class AboutPoint {
  const AboutPoint(this.title, this.body);
  final String title;
  final String body;
}

abstract final class AppAbout {
  static const purposeTitle = 'Ek jagah, sab kuch';
  static const purpose =
      'Approved Hai? is liye bana hai ke phone khareedne aur bechne walon ko PTA status, mobile tax aur '
      'registration ki saari public maloomat ek hi jagah, aasan zuban mein mil jaye — bina dhoke ke, '
      'bina kisi agent ke.';

  /// The disclaimer, point by point. Keep every claim here true to the code.
  static const points = [
    AboutPoint(
      'Independent app',
      'Approved Hai? ek private, independent app hai. Iska PTA, FBR, Pakistan Customs ya kisi bhi '
          'government idaray se koi talluq nahi, aur yeh unki taraf se nahi bola karti.',
    ),
    AboutPoint(
      'Sirf public maloomat',
      'App sirf wohi official public pages istemal karti hai jo koi bhi shakhs apne browser mein khol '
          'sakta hai (jaise DIRBS aur WeBOC). Koi hacking, koi chupa hua data, koi login ya password nahi.',
    ),
    AboutPoint(
      'Aap khud check karte hain',
      'IMEI check sirf aap ke kehne par hota hai, aur jawab seedha official site se aata hai. App koi '
          'phone register, approve ya block nahi karti.',
    ),
    AboutPoint(
      'Tax sirf andaza hai',
      'Tax ke amounts public slabs aur rates se nikalay gaye andazay hain. Payment se pehle final amount '
          'hamesha official site par confirm karein.',
    ),
    AboutPoint(
      'Aap ka data, aap ke paas',
      'Aap ki history aur IMEI sirf aap ke phone par rehte hain. Hamara koi server nahi, koi account '
          'nahi, koi tracking ya analytics nahi.',
    ),
    AboutPoint('Free, bina ads', 'App muft hai aur is mein koi ad, koi payment ya koi chupi fees nahi.'),
    AboutPoint(
      'Naam aur logo',
      'PTA, FBR, DIRBS, WeBOC aur phone brands ke naam unke maalikon ke hain; yahan sirf pehchan ke '
          'liye likhe gaye hain.',
    ),
  ];

  static const lastUpdated = 'December 2026';
}

/// The person behind the app. Contact details are public on purpose.
abstract final class AppDeveloper {
  static const name = 'Umair Hashmi';
  static const initials = 'UH';
  static const role = 'Mobile app designer & developer';
  static const pitch =
      'Main aisi apps banata hoon jo dekhne mein premium hon aur chalane mein aasan — Apple jaisi '
      'smoothness, desi zaroorat ke liye.';
  static const craft = ['Flutter apps', 'iOS & Android', 'UI / UX design', 'Motion & 3D UI', 'App branding'];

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
}
