# Approved Hai? — Google Play Console guide (December 2026)

Everything you need to publish **Approved Hai?** from your **organization** developer account, in Console order, with the exact text to paste. Policy facts were checked against Google's help pages on 3 December 2026. Links are listed at the end.

| | |
|---|---|
| App | Approved Hai? (Flutter), version `1.0.0+1` (versionName 1.0.0, versionCode 1) |
| Package (applicationId) | `pk.approvedhai.approved_hai`. **This is permanent once you upload.** Change it now if you want something else. |
| Target SDK | 36 (Android 16), from Flutter 3.47's `flutter.targetSdkVersion`. Play has required API 36 for new apps since 31 Aug 2026. |
| Min SDK | 23 |
| Developer contact | iam.umairimran@gmail.com |
| Privacy policy URL | `https://h-umairr.github.io/approved-hei-/privacy-policy.html` (see step 1.3) |
| Category | Tools |
| Price | Free, no ads, no in-app purchases |

---

## 0. What is in the zip

```
approved-hai-play-assets/
  assets/icon-512.png                    Play "App icon" (512×512, 32-bit, opaque)
  assets/feature-graphic.png             Play "Feature graphic" (1024×500, 24-bit, no alpha)
  assets/screenshots/phone/01..08-*.png  Play "Phone screenshots" (1440×2560, 9:16)
  assets/icon/icon-1024.png              Master icon (iOS App Store / launcher source)
  assets/icon/adaptive-*.png             Android adaptive layers + Android 13 themed (monochrome) icon
  PLAY_CONSOLE_GUIDE.md                  This file
  privacy-policy.md / .html              Privacy policy (host the .html)
  terms.md / .html                       Terms of use and disclaimer
  site/                                  Ready-to-host GitHub Pages site (index, privacy, terms)
  README.md                              How the assets are made and how to re-render them
```

The screenshots show the app's real screens, rendered from the code with sample data. Re-render them after any UI change with `tool/store/build_store.sh` (section 12).

---

## 1. Fix these in the app before you upload

These are blockers or likely rejection reasons. Each fix lives in a file outside `store/`, so whoever owns that file should apply it.

### 1.1 Release signing (blocker)

`android/app/build.gradle.kts` still signs release builds with the **debug** key. Play rejects debug-signed bundles.

**Create the upload key once.** Keep the file and the passwords safe: losing them means asking Google to reset the upload key.

```bash
mkdir -p ~/keys
keytool -genkeypair -v \
  -keystore ~/keys/approved-hai-upload.jks \
  -storetype PKCS12 \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -alias upload \
  -dname "CN=Umair Hashmi, O=Approved Hai, L=Karachi, C=PK"
```

(Change `L=` to your city. keytool asks for the password.)

**Create `android/key.properties`.** It is already git-ignored by `android/.gitignore`.

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=/Users/umairhashmi/keys/approved-hai-upload.jks
```

**Edit `android/app/build.gradle.kts`.** Add the imports and the properties loader at the very top, add `signingConfigs` inside `android { }`, and point `release` at it.

```kotlin
import java.io.FileInputStream
import java.util.Properties

val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) load(FileInputStream(f))
}

plugins { /* unchanged */ }

android {
    // ... unchanged ...

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}
```

Back up `approved-hai-upload.jks` and `key.properties` to a password manager or an encrypted drive. Never commit them.

### 1.2 Remove permissions the app does not use (strongly recommended)

The `camera` plugin (`camera_android_camerax`) merges **`RECORD_AUDIO`** into the app. Play then lists "Microphone" under the app's permissions, which does not match the privacy policy. It also adds `android.hardware.camera.any` as a *required* feature, which hides the app from devices without a camera. Add the `tools` namespace and these lines to `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
          xmlns:tools="http://schemas.android.com/tools">

    <!-- Merged by camera_android_camerax; the app never records audio. -->
    <uses-permission android:name="android.permission.RECORD_AUDIO" tools:node="remove"/>
    <!-- Merged by camera_android_camerax (maxSdk 28); the app writes nothing to shared storage. -->
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" tools:node="remove"/>
    <!-- No ads SDK: make sure no library adds the advertising ID. -->
    <uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove"/>
    <!-- Scanner is optional; typing the IMEI always works. -->
    <uses-feature android:name="android.hardware.camera.any" android:required="false" tools:replace="android:required"/>
```

After building, confirm the final permission list:

```bash
flutter build appbundle --release
# Merged manifest of the release build:
grep -o 'uses-permission[^>]*' build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml | sort -u
```

(If that path differs in your AGP version, run `find build/app/intermediates -name AndroidManifest.xml -path "*release*"`.)

Expected list: `INTERNET`, `ACCESS_NETWORK_STATE`, `CAMERA`, `VIBRATE`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, plus `WAKE_LOCK` or `FOREGROUND_SERVICE` only if a plugin needs it. There must be **no** `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE`, `RECORD_AUDIO`, `ACCESS_*_LOCATION`, `USE_EXACT_ALARM` or `AD_ID`. If a `FOREGROUND_SERVICE_*` permission appears, see 5.12.

### 1.3 Host the privacy policy, and link it inside the app (blocker)

Play requires a privacy policy link **in the store listing and inside the app**.

1. Host `store/site/` on GitHub Pages. Use a separate `gh-pages` branch so the internal `docs/` folder stays out of the site. GitHub Pages on a free plan needs a **public** repository.
   ```bash
   cd /Users/umairhashmi/StudioProjects/APP
   git worktree add --orphan -b gh-pages ../approved-hai-pages
   cp store/site/* ../approved-hai-pages/
   cd ../approved-hai-pages && git add . && git commit -m "Privacy policy and terms" && git push -u origin gh-pages
   ```
   Then on GitHub go to **Settings → Pages → Build and deployment → Deploy from a branch → `gh-pages` / root → Save**. After a minute, open `https://h-umairr.github.io/approved-hei-/privacy-policy.html` in a private window. It must load without a login.
2. In the app, add a "Privacy policy" row to Settings (and ideally the About screen) that opens that URL. Today Settings has a "Privacy" row with no link.

### 1.4 Make the in-app privacy wording match the Data safety form

The Data safety form (section 6) has to declare two things:

- IMEIs are sent to WeBOC and DIRBS when the user taps Check.
- Google ML Kit (the scanner) sends Google anonymous diagnostics.

So the store must not say "no data collected", and the app should not say "no analytics" without qualification. Suggested in-app wording for the Settings "Privacy" row and the About point "Aap ka data, aap ke paas":

> Koi account, ads ya tracking nahi. History sirf aap ke phone par. IMEI sirf aap ke kehne par official site ko jata hai.

The spec (§10) says "no data collected". Treat that as superseded: the honest label is "no data collected **by us**", while the IMEI lookups and the ML Kit diagnostics are disclosed.

### 1.5 Other checks before the first upload

- **Result screen stamp is clipped.** On a 390 dp wide screen it reads "APPR" instead of "APPROVED". `StampDrop` sits inside `SonarRings(size: 120)` in `result_view.dart`. Fix it, then re-render the screenshots: screenshot 01 shows the clipped stamp today.
- **Settings → Theme.** "System" wraps to "Syste / m" at 390 dp. Visible in the Settings screen.
- **16 KB memory pages.** Apps targeting Android 15+ must support 16 KB pages. Flutter 3.47 builds with NDK r28, which is fine. After the first upload, open **App bundle explorer** for the release and check that **Memory page size** reads "Supports 16 KB". If it doesn't, update the plugin it names (ML Kit, CameraX).
- **Exact alarms.** The app uses `SCHEDULE_EXACT_ALARM`, granted by the user and falling back to inexact. That is allowed without a declaration. Never add `USE_EXACT_ALARM`: Play restricts it to alarm-clock and calendar apps.
- **Photo picker.** `image_picker` uses the Android Photo Picker on Android 13+. No media permission or declaration is needed, as long as 1.2's check shows no `READ_MEDIA_*`.
- **Test a release build** on a real phone: `flutter run --release`. Check the scanner, a WeBOC check, the DIRBS sheet, news, notifications and sharing. R8 is on in release; `proguard-rules.pro` already silences the ML Kit CJK model warnings.

---

## 2. Organization account: what applies to you

- **Testing requirement (12 testers × 14 days).** Google's rule names "personal accounts created after November 13, 2023". **Organization accounts are not listed**, so you can go straight to production. Still run an internal test first (section 9). It costs one day and catches signing or crash problems.
- **Verification.** Your organization account was verified with a **D-U-N-S number**. Your legal name and address must match it exactly. The organization's name and address are shown publicly on the store listing. Keep the developer email working: Google sends policy mail there.
- **Developer name.** The store shows your account's developer name, not "Umair Hashmi" from the app. To credit Umair, use the developer page (Console → Store presence → Developer page) and the in-app Developer screen.
- **Android developer verification (sideloading ID).** Apps on a verified Play account that use Play App Signing are registered automatically. After the first upload, open **Console → Android developer verification** and confirm the app shows as registered.
- **Trader status (EU Digital Services Act).** Every account must declare trader or non-trader. If the organization is a registered business, choose **Trader**. EU and UK users will then see its address, phone and email, from 1 March 2027 in the EEA and UK. If you do not want that, you can leave out EEA countries in section 8. A free app with no revenue may still count as a trader if it belongs to a business.
- **Phone verification and contact.** Make sure the account's phone and email are verified (Console → Settings → Developer account).

---

## 3. Create the app

Console → **Home → Create app**

| Field | Value |
|---|---|
| App name | `Approved Hai? PTA & Tax Check` |
| Default language | English (United States) – en-US |
| App or game | App |
| Free or paid | Free. Note: a free app can't be made paid later. |
| Declarations | Tick: Developer Program Policies, US export laws, Play App Signing terms |

---

## 4. Build and upload

```bash
cd /Users/umairhashmi/StudioProjects/APP
flutter clean && flutter pub get
flutter build appbundle --release
# → build/app/outputs/bundle/release/app-release.aab
```

- **Play App Signing** is on by default for new apps. Keep it on: Google holds the app signing key and you sign uploads with the upload key from 1.1.
- Raise the build number for every upload by editing `pubspec.yaml` (`version: 1.0.1+2`) or passing `--build-number=2 --build-name=1.0.1`.
- Optionally, upload `build/app/outputs/native-debug-symbols.zip` (with `--split-debug-info`) or let Console extract it, for readable native crash reports.

---

## 5. App content (Console → Policy → App content)

Fill every item until each shows a green tick. Here are the answers for this app.

### 5.1 Privacy policy
`https://h-umairr.github.io/approved-hei-/privacy-policy.html`

### 5.2 App access
**All functionality is available without any access restrictions.**
There is no login. The PTA (DIRBS) check shows the official site's reCAPTCHA. The user solves it, so it is not an access restriction you control. You can still paste this note if Console offers an "Add instructions" option:

```text
No account or login. To try a check: on Home, type any 15-digit IMEI (e.g. 356938035643809) and tap "Check karein". The tax result comes from the public Pakistan Customs WeBOC page. Tap "PTA status" to open the public PTA DIRBS page; it shows its own reCAPTCHA which the user solves. The calculator, phone prices, guide and news work without an IMEI.
```

### 5.3 Ads
**No, my app does not contain ads.**

### 5.4 Content rating (IARC questionnaire)
- Email: iam.umairimran@gmail.com
- Category: **All Other App Types** (a utility, not a game, a social app or a news publisher). If Console suggests "Reference, News, or Educational", that is also fine; the answers below stay the same.
- Answers:
  - Violence, fear, sexuality, nudity, profanity or crude humour, drugs, alcohol, tobacco: **No**.
  - Gambling, simulated gambling, real-money contests: **No**.
  - Users interact or exchange content with each other inside the app (chat, profiles, user posts): **No**. Sharing a result card through Android's share sheet happens in other apps, not inside this one.
  - Shares the user's current physical location with other users: **No**. The city for prayer times is picked by hand and stays on the phone.
  - Purchase of digital goods: **No**.
  - Unrestricted internet access or web browsing: news articles open in a browser tab (Chrome Custom Tabs) and the DIRBS page opens in a web view, so users can follow links. If the questionnaire asks whether the app gives access to unrestricted web content, answer **Yes**. This usually adds a "Unrestricted internet" interactive-element notice and does not raise the age rating.
  - Does the app contain news or political content? Headlines from Pakistani tech sites: **Yes, news headlines**, if asked. Not political or graphic.
- Expected result: **IARC 3+ / PEGI 3 / ESRB Everyone**. In some regions an interactive-elements note may appear.

### 5.5 Target audience and content
- Target age groups: **18 and over**. Optionally also tick **16–17**, since teenagers buy phones too.
- Do **not** select any group under 13. That would bring in the Families policy.
- "Could your store listing unintentionally appeal to children?" **No**. Paste:

```text
Approved Hai? is a utility for adults and older teens who buy or sell mobile phones in Pakistan: it checks a phone's PTA status and estimates import tax. The cat mascot is a brand character in a finance/telecom utility; there are no games, rewards or child-directed content.
```

Why 18+: the core use is buying phones and paying tax. Choosing only 18+ (or 16+) keeps the app outside Families and teen-specific requirements, and matches the real audience.

### 5.6 News apps
"Is your app a news app?" **No.**
Google's News declaration applies only to apps in the **News & Magazines** category that call themselves news or magazine apps. Approved Hai? is in **Tools**, and its main function is IMEI checks. The headlines are a side feature that links to publishers. If a reviewer asks, the app already shows the source and time on each headline and keeps article text on the publisher's site.

### 5.7 COVID-19 contact tracing and status apps
If shown: **My app is not a publicly available COVID-19 contact tracing or status app.**

### 5.8 Data safety
See section 6 for every answer and the reasoning behind it.

### 5.9 Government apps
"Is your app developed by or on behalf of a government?" **No.**

You need no proof of authorization because the app makes no claim of affiliation. Keep this text ready for an appeal or a reviewer question:

```text
Approved Hai? is an independent app by a private developer. It is not affiliated with, endorsed by, or acting on behalf of the Pakistan Telecommunication Authority (PTA), the Federal Board of Revenue (FBR), Pakistan Customs or any other government entity, and it does not claim to be. It uses no government logos, emblems or names in its icon, title or graphics. At the user's request it opens publicly available pages that anyone can use in a browser (https://dirbs.pta.gov.pk/ and https://www.weboc.gov.pk/) and shows their response; it does not bypass captchas, does not register, approve or block devices, and takes no payments. The disclaimer and the source links appear in the store description, on the onboarding screen, on every result and in Settings → About. Tax figures in the calculator are labelled as estimates with a prompt to confirm on the official site.
```

Policy context: Play's Misrepresentation policy asks apps that give government information without being affiliated to "include easy-to-see information sources" in the description and to "make it clear that the app doesn't represent a government". The full description in section 7 does both.

### 5.10 Financial features
**My app doesn't provide any financial features.** The tax calculator is informational: no payments, loans, banking, crypto or money transfers.

### 5.11 Health
**My app does not have any health features.** Namaz reminders are not health features.

### 5.12 Permissions declarations (only if Console asks)
- **Exact alarm.** The app uses `SCHEDULE_EXACT_ALARM`, which the user grants. There is no declaration for it. Declaration forms exist only for `USE_EXACT_ALARM`, which the app must not use.
- **Photo and video permissions.** Not applicable: the photo picker needs no permission. If Console asks because a library added `READ_MEDIA_IMAGES`, remove that permission (see 1.2) rather than declaring it.
- **Foreground service.** Not applicable. If a `FOREGROUND_SERVICE_*` permission shows up in the merged manifest, find the plugin that adds it and remove it.
- **Camera, notifications.** These are normal runtime permissions with no Play declaration. Ask for them in context: camera when the scanner opens, notifications after the reminders explanation sheet. The app already does both.

### 5.13 Advertising ID
"Does your app use advertising ID?" **No.** Check the merged manifest from 1.2 to be sure.

### 5.14 Account deletion
Not applicable: the app has no accounts. The Data safety form says "My app doesn't allow users to create an account".

---

## 6. Data safety form, with reasoning

Google's definitions:

- **"Collected"** means data transmitted off the device by your app or an SDK in it, whatever the destination. Data processed only on the device is not collected.
- **"Shared"** means data transferred to a third party. It does **not** include transfers "based on a specific user-initiated action, where the user reasonably expects the data to be shared".
- **Device or other IDs** explicitly includes **IMEI**.

What actually leaves the phone:

| Flow | Destination | Who sends it | What |
|---|---|---|---|
| Tax check | `www.weboc.gov.pk` | App (HTTPS POST) on the user's tap | The IMEI the user typed or scanned |
| PTA check | `dirbs.pta.gov.pk` (in-app web view) | App pre-fills the field and the user submits | The IMEI |
| Scanner | Google (ML Kit) | ML Kit SDK | Device model, OS, app version, performance metrics, error codes, a per-installation ID (no images, no IMEIs) |
| News | Publisher RSS and image servers | App | Ordinary web requests, no user data |
| Dollar rate | `currency-api.pages.dev` / jsDelivr CDN | App | Ordinary web request, no user data |
| Tax-rate table | `raw.githubusercontent.com` / jsDelivr | App | Ordinary web request, no user data |
| History, notes, shop name, settings, error log | Nowhere: on-device database and files | n/a | n/a |
| Share card or error log | Wherever the user picks in the share sheet | The user, via Android | Masked IMEI on the card; the log has IMEIs masked |

### Answers

**Data collection and security**
- Does your app collect or share any of the required user data types? **Yes**
- Is all of the user data collected by your app encrypted in transit? **Yes.** WeBOC, DIRBS and ML Kit all use HTTPS.
- Which of the following methods of account creation does your app support? **My app does not allow users to create an account**
- Data deletion URL: leave empty (optional for apps without accounts).

**Data types.** Tick only these two categories.

1. **Device or other IDs**
   - Collected: **Yes**. Shared: **No**.
   - Processed ephemerally? **No**. The government sites' retention is outside your control, so don't claim ephemeral.
   - Required or optional? **Users can choose whether this data is collected.** An IMEI is sent only when the user taps Check, and the scanner (ML Kit) runs only when opened. The calculator, prices, guide and news work without either.
   - Purposes: **App functionality** (the IMEI lookup the user asked for) and **Analytics** (ML Kit's per-installation ID, used by Google for diagnostics).
2. **App info and performance → Diagnostics**
   - Collected: **Yes**. Shared: **No**. Ephemeral: **No**.
   - Required or optional? **Users can choose.** Only sent when the scanner is used.
   - Purpose: **Analytics** (ML Kit performance metrics and error codes).

**Everything else: not collected.**
- Location, personal info, financial info, health, messages: no.
- Photos and videos: camera frames and the picked image are analysed on the device and never uploaded.
- Audio, files and docs, calendar, contacts: no.
- App activity, web browsing: no analytics SDK and no browsing history kept.
- Crash logs: the local log is never uploaded by the app. The user may choose to share it from Settings, which is a user-initiated share.

**Why the IMEI lookups are "collected" but not "shared".** The app transmits the IMEI off the device, so it is collected. But the user types or scans it and taps Check expecting it to go to the official page, so the transfer to WeBOC or DIRBS is exempt from "sharing" as a user-initiated transfer. You, the developer, never receive it.

**Why ML Kit is declared.** Google's ML Kit data-disclosure page says ML Kit sends device info, app info, per-installation identifiers, performance metrics and error codes to Google "for diagnostics and usage analytics", and "does not transfer this data to third-parties". SDK collection counts as the app's collection, and Google is the SDK provider, not a "third party" in the sharing sense.

**Why the news, rate and tax-table downloads are not declared.** They fetch public files and send no user data. Every internet request exposes an IP address to the server, but the app doesn't collect or use it, and you run no server.

Resulting store label (approximately): *"This app may collect Device or other IDs and App info and performance. Data is encrypted in transit. No data shared with third parties."* This matches the privacy policy.

---

## 7. Main store listing (Grow users → Store presence → Main store listing)

### App name (30 max)
<!-- APP_NAME -->
```text
Approved Hai? PTA & Tax Check
```
Alternative: `Approved Hai? IMEI & Tax Check` (30). "PTA" appears only as a description of what the app checks, never as a brand or logo.

### Short description (80 max)
<!-- SHORT_DESCRIPTION -->
```text
Check PTA status and mobile tax by IMEI before you buy. Scan the box, no login.
```

### Full description (4000 max)
<!-- FULL_DESCRIPTION -->
```text
Phone lene se pehle, check karein.

Approved Hai? helps you check a phone's PTA status and estimate its mobile tax before you buy it. Type the IMEI or scan it from the box, and see the answer in seconds: approved, tax due, blocked or cloned.

Made for buyers, overseas Pakistanis and mobile shopkeepers. Simple Roman Urdu, a clean design and no clutter.

WHAT YOU CAN DO

- PTA status check: see whether a phone's IMEI shows as compliant (approved), non-compliant or duplicate on the PTA DIRBS page. The app opens the official page for you and fills in the IMEI, and you complete the check yourself.
- Mobile tax by IMEI: see the duty amount Pakistan Customs (WeBOC) shows for that IMEI.
- Mobile tax calculator: estimate PTA tax for any phone value, on passport or CNIC (filer and non-filer), at today's dollar rate. Works offline.
- IMEI scanner: point the camera at the box sticker or a *#06# screenshot. The app reads IMEI 1 and IMEI 2 for you, with no typing.
- Batch scan for shops: scan a stack of boxes and check them all in one go.
- Result card for WhatsApp: share a clean card with the status and tax. The IMEI is masked.
- Phone prices: popular models with their estimated tax.
- PTA guide: how to register a phone, PSID, and the 60-day and 120-day rules, explained simply.
- Mobile news: PTA, tax and launch headlines from Pakistani tech sites in one place. Turn any source off.
- Reminders (optional): Namaz times for your city and short daily tips.
- History and notes: every check is saved on your phone. Search it and add notes like "Ali bhai ka phone, 25k".
- Light and dark themes, sounds and haptics you can turn off.

PRIVATE BY DESIGN

- No account and no login.
- No ads and no in-app purchases.
- We run no servers. Your history, notes and settings stay on your phone.
- An IMEI leaves your phone only when you tap Check, and it goes straight to the official public page.
- Camera images are read on your phone and never uploaded.

WHERE THE INFORMATION COMES FROM

The app shows information from public pages that anyone can open in a browser:
- PTA DIRBS: https://dirbs.pta.gov.pk/
- Pakistan Customs WeBOC: https://www.weboc.gov.pk/
Tax amounts in the calculator are estimates based on published tax slabs and exchange rates. Always confirm the final amount on the official website before you pay.

IMPORTANT: NOT AFFILIATED WITH ANY GOVERNMENT BODY

Approved Hai? is an independent app made by a private developer. It is not affiliated with, endorsed by or acting for the Pakistan Telecommunication Authority (PTA), the Federal Board of Revenue (FBR), Pakistan Customs or any other government body. It does not register, approve, unblock or block phones, and it does not take payments. PTA, FBR, DIRBS, WeBOC and phone brand names belong to their owners and are used only to identify those services and products.

Questions or feedback: iam.umairimran@gmail.com
Privacy policy: https://h-umairr.github.io/approved-hei-/privacy-policy.html
```

The description covers the Pakistan search terms people use ("PTA status", "PTA tax", "IMEI", "mobile tax calculator", "DIRBS", "non-PTA") in natural sentences. Play penalises keyword lists and repetition, so don't add a "keywords:" line.

**Metadata rules this text follows:**
- No emojis in the title or short description.
- No "best", "#1", "top", "free" or "new" claims, and no calls to action like "download now".
- No "official" or "govt" describing the app.
- The government sources are named and a disclaimer is included, as the Misrepresentation policy requires.

### Graphics

| Console field | File |
|---|---|
| App icon | `assets/icon-512.png` |
| Feature graphic | `assets/feature-graphic.png` |
| Phone screenshots (upload in this order) | `assets/screenshots/phone/01-pta-status.png` … `08-privacy.png` |
| 7-inch / 10-inch tablet screenshots | Optional. Skip for v1. Upload at least 4 later if you want tablet promotion. |
| Video | None |

The assets follow Play's guidance:

- **Icon.** A full-bleed square; Play applies the rounded mask. No ranking badges or text.
- **Feature graphic.** A lime background. Play advises against pure white, black or dark-grey backgrounds, which blend into the store. The focal point is centred and nothing important sits near the edges.
- **Screenshots.** Real app screens with no device frame: Play advises against "device imagery", which quickly looks dated. The captions take up less than 20% of each image, with no calls to action and no store badges. Eight 9:16 shots at 1080 px or more meet the "at least four at 1080 px" bar for recommendation formats.

Screenshot captions, for reference:
1. PTA STATUS CHECK — "Phone lene se pehle, PTA status check"
2. MOBILE TAX CALCULATOR — "Tax ka hisaab second mein"
3. IMEI SCANNER — "Dabba scan, IMEI haazir"
4. FOR SHOPKEEPERS — "Dukaandaron ke liye batch scan"
5. SHARE — "WhatsApp pe result card"
6. REMINDERS — "Namaz aur tips reminders"
7. MOBILE NEWS — "Mobile news ek jagah"
8. PRIVATE BY DESIGN — "Aap ka data sirf aap ke phone par"

Screenshots show sample handsets and amounts. If a reviewer asks, they are illustrative data shown in the real app.

### Category, tags and contact (Store presence → Store settings)
- App category: **Tools**.
- Tags: Console offers a fixed list, up to 5. Pick the closest matches to *tools / utilities*, *calculator*, *shopping* and *consumer electronics or mobile phones*. Skip any tag that isn't on the list.
- Email: `iam.umairimran@gmail.com` (required, public).
- Phone: optional and public. Leave it empty unless you want calls.
- Website: `https://h-umairr.github.io/approved-hei-/`
- External marketing: leave it on.

---

## 8. Countries, pricing and devices

- **Countries/regions:** Production → Countries/regions → **Add countries/regions**. Select **Pakistan**, then add the rest for overseas Pakistanis. The simplest choice is **all countries**. At minimum include UAE, Saudi Arabia, Qatar, Oman, Kuwait, Bahrain, United Kingdom, United States, Canada, Australia, Germany, Italy, Spain, France, Malaysia and China. The calculator's passport mode is aimed at people bringing phones home. If you prefer not to show trader details in the EU (section 2), leave out EEA countries.
- **Price:** Free.
- **Devices:** default (phones and tablets). Chromebooks and Android XR: leave the defaults. Wear OS, TV and Auto: not applicable.

---

## 9. Releases

### 9.1 Internal testing (one day, recommended)
1. Testing → **Internal testing → Create new release**.
2. Upload `app-release.aab`. Confirm the **Play App Signing** prompt.
3. Release name: `1.0.0 (1)`. Release notes: see 9.3.
4. **Testers** tab: create an email list (yours plus 1–5 people) and copy the opt-in link.
5. Install from the Play Store link on a real phone. Run a WeBOC check, a DIRBS check, the scanner, notifications and share.

### 9.2 Production
1. **Production → Create new release → Add from library**, choosing the same bundle, or upload a new versionCode.
2. Paste the release notes, then **Next → Save → Go to Publishing overview → Send changes for review**.
3. Managed publishing is optional. Turn it on (Publishing overview) if you want to choose the go-live moment after approval.
4. Staged rollout: a new app can start at 100%. If you want a cautious start, use 20% and raise it after a day with no crashes.

### 9.3 Release notes (500 max)
<!-- RELEASE_NOTES -->
```text
First release of Approved Hai?
- PTA status check by IMEI (opens the PTA DIRBS page for you)
- Mobile tax by IMEI from WeBOC, plus an offline tax calculator
- IMEI scanner for box stickers and screenshots, batch scan for shops
- WhatsApp result card, phone prices, PTA guide and mobile news
- Optional Namaz and tips reminders
No account, no ads. Not affiliated with PTA, FBR or Pakistan Customs.
```

---

## 10. Pre-launch report and review

- **Pre-launch report.** After any upload to a testing or production track, Play runs the app on real devices in Firebase Test Lab, capacity permitting. Open **Release → Testing → Pre-launch report**. Fix every crash. Look at the accessibility warnings, such as touch targets and contrast, and fix the easy ones. The robot may hit WeBOC; that is harmless.
- **Review time.** Google says reviews take up to **7 days, or longer in exceptional cases**. New apps and new accounts often get the longer, more thorough review. Plan for a week and don't change the listing while it is in review: each change can restart the review.
- **If rejected.** The email names the policy. Fix the issue, raise the versionCode if code changed, and resubmit. If you think it's a mistake, appeal from the **Policy status** page with the text from 5.9. The usual risks for this app are misrepresentation (implied government affiliation), metadata (keyword stuffing) and a Data safety mismatch. This guide addresses all three.

---

## 11. Pre-submission checklist

**App**
- [ ] Release build signed with the upload key (1.1), not debug.
- [ ] `targetSdk` = 36, `minSdk` = 23, versionCode raised for every upload.
- [ ] Merged manifest: no `RECORD_AUDIO`, `READ_MEDIA_*`, `AD_ID`, location or `USE_EXACT_ALARM` (1.2).
- [ ] Privacy policy link inside the app opens the hosted page (1.3).
- [ ] In-app privacy wording matches the Data safety form (1.4).
- [ ] The disclaimer "not affiliated with PTA/FBR/Pakistan Customs" appears on onboarding, results and About.
- [ ] No PTA, FBR or Customs logo, state emblem, "Official" or "Govt" anywhere in the app, icon or graphics.
- [ ] Result stamp shows "APPROVED" in full (1.5). Screenshots re-rendered after UI changes.
- [ ] Release build tested on a real phone: scan, WeBOC, DIRBS, news, reminders, share.
- [ ] App bundle explorer shows 16 KB page-size support.

**Console**
- [ ] Privacy policy URL loads in a private window.
- [ ] App access, Ads, Content rating, Target audience, News, Data safety, Government apps, Financial features, Health and Advertising ID all show a green tick.
- [ ] Store listing: name, short and full description pasted; icon, feature graphic and 8 screenshots uploaded.
- [ ] Category Tools, contact email and website set.
- [ ] Countries chosen, price Free.
- [ ] Internal test installed from Play and smoke-tested.
- [ ] Pre-launch report shows no crashes.
- [ ] Production release created with release notes, then **Send changes for review**.

---

## 12. Regenerating the assets

```bash
tool/store/build_store.sh               # brand assets, launcher icons, screenshots, policy HTML, checks, zip
tool/store/build_store.sh --no-icons    # same, but leave the launcher icons alone
STORE_SHOT=01 flutter test tool/store/render_screenshots_test.dart   # one screenshot
STORE_DEVICE_FRAME=1 flutter test tool/store/render_screenshots_test.dart  # generic phone frame (not recommended for Play)
```

See `store/README.md` for how the screenshots are driven: the real app through the journey test harness, with demo data.

---

## Sources (checked 3 December 2026)

- Target API level: https://developer.android.com/google/play/requirements/target-sdk and https://support.google.com/googleplay/android-developer/answer/11926878
- Testing requirement for new personal accounts: https://support.google.com/googleplay/android-developer/answer/14151465
- Organization account requirements (D-U-N-S): https://support.google.com/googleplay/android-developer/answer/13628312
- Android developer verification FAQ: https://developer.android.com/developer-verification/guides/faq
- Trader status: https://support.google.com/googleplay/android-developer/answer/17594752
- Misrepresentation / government information: https://support.google.com/googleplay/android-developer/answer/9514050
- News apps declaration: https://support.google.com/googleplay/android-developer/answer/10523915
- Exact alarm permissions: https://support.google.com/googleplay/android-developer/answer/16558241
- Photo and video permissions: https://support.google.com/googleplay/android-developer/answer/14115180
- Foreground services: https://support.google.com/googleplay/android-developer/answer/13392821
- Data safety: https://support.google.com/googleplay/android-developer/answer/10787469
- ML Kit data disclosure: https://developers.google.com/ml-kit/android-data-disclosure
- Content ratings: https://support.google.com/googleplay/android-developer/answer/188189
- Target audience and content: https://support.google.com/googleplay/android-developer/answer/9867159
- Financial features declaration: https://support.google.com/googleplay/android-developer/answer/13849271
- Health apps declaration: https://support.google.com/googleplay/android-developer/answer/14738291
- Privacy policy and user data: https://support.google.com/googleplay/android-developer/answer/9859455
- Advertising ID: https://support.google.com/googleplay/android-developer/answer/6048248
- Preview assets (icon, feature graphic, screenshots): https://support.google.com/googleplay/android-developer/answer/9866151
- Metadata policy: https://support.google.com/googleplay/android-developer/answer/9898842
- Review times: https://support.google.com/googleplay/android-developer/answer/9859751
- Pre-launch report: https://support.google.com/googleplay/android-developer/answer/9842757
- 16 KB page sizes: https://developer.android.com/guide/practices/page-sizes
- Policy updates 2026: https://support.google.com/googleplay/android-developer/answer/16926792 and https://support.google.com/googleplay/android-developer/answer/18100766

Points Google doesn't state outright, so plan for some uncertainty:

- That organization accounts are exempt from the 12-tester rule. The rule names only personal accounts.
- The exact wording of the IARC questions, which changes from time to time.
- The final store tag list, which Console shows only when you open it.
