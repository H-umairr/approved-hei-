# Approved Hai? — design spec

Date: 2026-12-03 · Status: approved in brainstorming, awaiting spec review
Project folder: `/Users/umairhashmi/StudioProjects/APP`
Source docs: `/Users/umairhashmi/Desktop/untitled folder/` (`API_NOTES.md`, `DEVELOPER_GUIDE.md`, `samples/*.html`)
Research: `docs/reports/PTA mobile tax app research.md` (notes in `docs/research_notes/PTA mobile tax app research/`)
Visual concepts: `docs/brand/mascot-concepts.html`, `docs/brand/screens-concept.html`

## 1. Goal

A free Flutter app for Android and iOS that tells a Pakistani buyer, user or shopkeeper, from one IMEI:

1. whether the phone is PTA approved (DIRBS status), and
2. how much PTA tax it owes (WeBOC duty, plus an offline calculator).

It also carries a phone-price list with tax per model, a Pakistan mobile-news feed, history with notes, batch scanning for shops, and a branded share card for WhatsApp. It must feel premium and Apple-like, not like a government app.

### Non-goals (v1)

- No backend, no Firebase, no analytics, no accounts.
- No ads, no in-app purchases.
- No Urdu script or RTL layout. Labels are English; helper text is Roman Urdu.
- No captcha bypass, ever. DIRBS checks always go through the user.
- No phone registration or PSID payment inside the app; we link to the official channels.
- No web or desktop build.

## 2. Brand

| Item | Decision |
|---|---|
| Name | **Approved Hai?** |
| Tagline | "Phone lene se pehle, check karein." |
| Store title | "Approved Hai? PTA Check & Mobile Tax" ("PTA" only as a keyword) |
| Mascot | **Billo**, a chubby desi cat detective: white fur, orange patch over one eye, green eyes, cobalt collar with a gold tick bell, cobalt magnifying glass |
| Voice | Friendly bazaar Roman Urdu in helper text: "Dabbe ka barcode frame mein laayein." Never "please", never "successfully", no exclamation marks on system copy except mascot speech |

Never use the PTA or FBR logo, the state emblem, the words "Official" or "Govt", or a name containing "Asaan", "Sahulat" or "Pak" (they read as government).

### Colour tokens

Light theme (default):

| Token | Hex | Use |
|---|---|---|
| `canvas` | `#F5F7FC` | page background |
| `surface` | `#FFFFFF` | cards, tiles, navbar |
| `border` | `#E3E8F4` | hairlines |
| `ink` | `#0F1A3A` | text, selected nav disc, dark buttons, calculator total card |
| `textSecondary` | `#64708A` | supporting text |
| `cobalt` | `#1D4ED8` | brand fill: hero cards, scan disc, primary buttons |
| `cobaltLight` | `#3F72F6` | gradient start, highlights |
| `cobaltDeep` | `#1534A4` | gradient end |
| `onCobalt` | `#FFFFFF` | text and icons on cobalt |
| `mint` | `#7CF0B8` | accent on dark/cobalt surfaces ("?" in the wordmark, valid-IMEI tick) |

Status colours never reuse the brand colour:

| Status | Solid | Tint | Text |
|---|---|---|---|
| Approved | `#16A34A` | `#DCFCE7` | `#14532D` |
| Tax due / valid-unregistered | `#D97706` | `#FFF4E5` | `#7C3A03` |
| Blocked / non-compliant / cloned | `#DC2626` | `#FEE2E2` | `#7F1D1D` |
| Unknown | `#64708A` | `#EEF1F7` | `#334155` |

Dark theme (follows the system): canvas `#0B1020`, surface `#141B2E`, border `#232C45`, ink becomes `#F2F5FF`, cobalt fills become `#2F62E8` (white text passes AA at 5.2:1) and blue text uses `#8EAEFF`. Status solids stay; tints drop to 16% alpha.

Hero cards use a 150° gradient `cobaltLight → cobalt → cobaltDeep`. Everything else is solid.

### Typography

Plus Jakarta Sans (OFL), bundled, weights 400/500/600/700/800. Money and IMEI digits use tabular figures. Scale: display 32/800, title 21/800, headline 17/700, body 14/500, caption 12/500, micro 11/600. Respect system text scale up to 1.6×.

### Iconography

- Navbar and inline UI: Lucide line icons (`lucide_icons_flutter`), 22 px.
- Tiles, onboarding, empty states, result accents: Microsoft Fluent Emoji 3D PNGs (MIT), 256 px, in `assets/icons3d/`. Where Fluent lacks an object, draw a shaded custom icon in the same style as the mockup tiles.

## 3. Users and key journeys

- **Buyer** checks a used phone before paying (OLX meet-up, market stall).
- **Owner** checks why their SIM stopped working or how much tax they owe.
- **Overseas Pakistani** compares passport vs CNIC tax for a phone they brought.
- **Shopkeeper** scans many boxes, notes each one and shares a result card with a customer.

Every journey starts from one IMEI and ends on the result screen, which saves to history.

## 4. Screens and navigation

Router: `go_router` with a `StatefulShellRoute` for the five tabs.

Floating pill navbar, ported from AntiBott's `AppNavBar` (`antibott-app/lib/app/custom_widgets/navigation/app_navigation.dart`) with the same anatomy: **Home · Phones · [Scan] · News · History**, two 48 px discs each side of a 58 px cobalt Scan disc, 6 px pill padding, gaps computed from the width (clamped 2–16 px), `surfaceRaised` fill, a cobalt-tinted 1 px border, `Elevation.floating` plus a cobalt glow shadow, safe-area bottom inset. Details in §7.6. Tab content extends behind the pill and reserves `navBarClearance(context)` (bottom inset + 96 px). On pushed pages the pill slides down (`AnimatedSlide` to offset 1.4, `Motion.emphasized`) and fades out, as in AntiBott's `AppShell`.

| Screen | Route | Contents |
|---|---|---|
| Splash | `/splash` | See §7.2 |
| Onboarding | `/welcome` | 3 slides (Check, Scan, Share) + disclaimer acknowledgement; shown once |
| Home | `/home` | Greeting; cobalt hero card with IMEI field, scan button, live validity line, "Check karein" button; Billo peeking over the card; "Jaldi kaam" 2×2 tiles (Tax calculator, Batch scan, Phone prices, PTA guide); latest 3 news headlines |
| Scanner | `/scan` (full-screen modal) | Camera, guide frame, mode switch Barcode / Text (OCR) / Gallery, torch, detected IMEI chips (IMEI 1, IMEI 2), "Check" button |
| PTA check sheet | modal sheet over result | DIRBS WebView, our header ("Captcha tick karein, baqi hum kar lenge"), close button, fallbacks |
| Result | `/result/:id` | Status hero with stamp and Billo mood; tax card (WeBOC); device card; PTA message; actions: WhatsApp share, add note, re-check, register guide; source footer |
| Tax calculator | `/calculator` | Mode segmented control (Passport / CNIC filer / CNIC non-filer); model picker or USD value slider; rate line; total card with breakdown bar; $500 cliff tip |
| Phones | `/phones` | Search, brand chips, list of curated phones with PKR price and passport/CNIC tax; detail sheet opens the calculator prefilled |
| News | `/news` | Source chips, headline cards (thumbnail, source, time), pull to refresh; tap opens the article in the in-app browser |
| History | `/history` | Search by IMEI, model or note; filters by status; swipe to delete with an undo snackbar; batch lists as groups |
| Batch | `/batch` | Continuous scan; list of IMEIs with per-row tax status; "Sab check karein" runs WeBOC sequentially; PTA status per row on demand |
| Share card | `/share/:id` | Rendered card preview, WhatsApp and Save image buttons |
| PTA guide | `/guide` | How to register (DIRBS DRS, *8484#), PSID payment, 60-day and 120-day rules, complaint channels, all linking to official sites |
| Settings | `/settings` | Sound, haptics, theme (system/light/dark), shop name for share cards, data date, disclaimer, report a problem, licences |

## 5. Features

### 5.1 IMEI input and validation

- Accept digits only; format as `35 693803 564380 9` while typing (display only).
- Valid = exactly 15 digits and a Luhn pass. Show a live mint tick ("Valid IMEI") or a quiet hint ("15 digit chahiye", "Number galat lag raha hai").
- Paste from clipboard strips spaces, dashes, slashes and labels like `IMEI1:`.
- Helper: "`*#06#` dial karein, IMEI screen par aa jayega." Android shows an "Open dialer" chip that launches `tel:*%2306%23` (pre-fills only). iOS shows instructions only, because iOS refuses `tel:` links with `*` or `#`.
- The app never tries to read the device's own IMEI (blocked on Android 10+ and iOS).

### 5.2 Scanner

| Mode | Package | Rules |
|---|---|---|
| Barcode | `mobile_scanner` 7.5.x | Formats: Code-128 only. Wide, short scan window. Accept only 15-digit values that pass Luhn (rejects EAN, 16-digit IMEISV, serials). Torch and pinch zoom. |
| Text (OCR) | `google_mlkit_text_recognition` 1.0.x + `camera` | Keep text inside the guide box. Fix O→0, I/l→1, S→5, B→8, Z→2 only inside digit-heavy runs. Allow spaces, dashes, slashes and dots between digits. Require 15 digits + Luhn. Accept a value only after 3 consecutive frames agree. Throttle to one frame per ~300 ms and drop frames while busy. Pair numbers with "IMEI1"/"IMEI2" labels by position; ignore MEID, EID, S/N and ICCID lines. |
| Gallery | `image_picker` | Run barcode (`analyzeImage`) and OCR on the picked file; always show a confirm step with the found IMEIs. |

Barcode and OCR use separate camera owners; switching modes disposes one controller before starting the other. On a confirmed IMEI: scan beep, medium haptic, chip animates in. Dual-SIM boxes yield up to two chips; the user can check one or both.

Platform minimums: iOS 15.0, Android minSdk 23. Camera permission copy: "IMEI scan karne ke liye camera chahiye." If denied, show an inline card with "Settings kholein" and keep manual entry available.

### 5.3 Tax lookup (WeBOC)

Follow `DEVELOPER_GUIDE.md` exactly:

1. `GET https://www.weboc.gov.pk/Shared/MobileDeviceDutyInformation.aspx`, follow the redirect, keep the `(S(...))` session URL.
2. Parse `__VIEWSTATE`, `__VIEWSTATEGENERATOR`, `__EVENTVALIDATION`.
3. `POST` the form with `MobileDeviceDutyInformation$IMEI_Search=<imei>` and `MobileDeviceDutyInformation$IMEI_Search_btn=Search`.
4. Parse `#MobileDeviceDutyInformation_Total_textBox` and the `#MobileDeviceDutyInformation_mobileDeviceInfo` rows, or `#MobileDeviceDutyInformation_lblContainerStatus` for "No Record Found."

Implementation: `http` client with a `User-Agent`, connect timeout 20 s, read timeout 30 s; `html` package for parsing. Cache hidden fields in memory and reuse them with a fresh session URL; on `Error.aspx` or an empty result, drop the cache and run the full flow once more.

Result model: `DutyResult.found(totalPkr, totalText, device{tac, brand, productDescription, marketingName, manufacturer, model})`, `DutyResult.notFound(message)`, or a failure (§8).

Caching and politeness: store each result in `duty_cache` for 24 h; a repeat check within that window reads the cache. Allow at most one WeBOC request every 3 s across the app; batch mode queues requests.

### 5.4 PTA status (DIRBS)

DIRBS has Google reCAPTCHA v2 and no API, so the user solves the captcha in a WebView:

1. Open a modal sheet with `webview_flutter` loading `https://dirbs.pta.gov.pk/`, JavaScript and DOM storage on.
2. On each page finish, run a script that returns `div.seo-score-content` (`p.text` and the `img` file name) as JSON, or `null`.
3. On the form page, fill `#imei` with the validated digits (validation guarantees no script injection). The user ticks the captcha and taps Check.
4. On the result page, close the sheet and map the message.

Never hide, alter or auto-submit the captcha. We may inject CSS that hides the site header and footer to keep the sheet focused.

Status mapping (check in this order; keep the full PTA message on screen whatever the mapping says):

| Message contains | Status | Stamp | Billo mood |
|---|---|---|---|
| `duplicated` or `cloned` | `cloned` | "CLONED" red | shocked |
| `non-compliant` or `non complaint` | `nonCompliant` | "BLOCK HOGA" red | shocked |
| `blocked`, `stolen`, `lost` | `blocked` | "BLOCKED" red | shocked |
| `fraud` | `fraud` | "FRAUD" red | shocked |
| `not registered`, `unregistered`, or `valid` without `compliant` | `validUnregistered` | "TAX BAQI" amber | worried |
| `compliant` or `approved` | `approved` | "APPROVED" green | happy |
| anything else | `unknown` | none, grey card | thinking |

Only the cloned wording is verified against a real response (`samples/dirbs_result.html`). Before release, collect real responses for the other statuses and update the keywords.

Fallbacks shown in the sheet and on errors:

- "SMS 8484": opens the SMS composer to 8484 with the IMEI as the body (`sms:8484?body=<imei>`). The reply arrives in the user's inbox; the app does not read SMS.
- "PTA DVS app kholein": opens Play Store `pk.gov.dirbs.dvs_public_pta` or App Store id `6737221141`.

### 5.5 Result

- The status hero shows a stamp that drops in (scale 1.6 → 1, rotate −8°, small shake, dust particles), with a stamp thud and a notification haptic matching the status.
- Billo shows the mood from §5.4. Approved adds light confetti.
- Tax card: WeBOC total in large tabular digits with a count-up, plus "Late filing par 10% jurmana" when WeBOC returns its note. If WeBOC has no record, show "WeBOC par record nahi mila" and offer the calculator.
- Device card: model, manufacturer, masked IMEI (`3569 •••• •••• 809`), PTA message, checked-at time.
- If PTA status is not checked yet, the hero shows "PTA status check karein" with the DIRBS button; tax still shows.
- Actions: WhatsApp share, add or edit note, re-check, "Register kaise karein" (guide).
- Footer: "Source: Pakistan Customs (WeBOC), PTA DIRBS. Hum PTA ki app nahi."

### 5.6 Tax calculator (offline)

Slabs effective 1 July 2026 (FY 2026-27), bundled in `assets/data/tax_slabs.json` with `effectiveFrom` and `sourceNote`:

| FBR value (USD) | Regulatory duty (Rs) | Sales tax | CNIC extra customs duty | CNIC s.148 income tax (Rs) | Mobile levy (Rs) |
|---|---|---|---|---|---|
| ≤ 30 | 240 | 18% | 4% of value | 100 (smartphone; 70 feature phone) | 100 |
| > 30 – 100 | 2,400 | 18% | 4% | 100 | 200 |
| > 100 – 200 | 6,000 | 18% | 4% | 100 | 200 |
| > 200 – 350 | 8,800 | 18% | 4% | 970 | 1,800 |
| > 350 – 500 | 12,000 | 18% | 4% | 5,000 | 4,000 |
| > 500 – 700 | 17,600 | 25% | 4% | 11,500 | 8,000 |
| > 700 | 17,600 | 25% | 4% | 11,500 | 16,000 |

Formula (`CV` = USD value × rate):

- Passport: `RD + ST × (CV + RD) + levy`
- CNIC filer: `CD = 4% × CV`; `ST × (CV + RD + CD)`; total `RD + CD + ST + IT + levy`
- CNIC non-filer: as CNIC filer with income tax doubled

Golden test: iPhone 16 Pro, $878, Rs 276.42/$ → passport Rs 98,674; CNIC filer Rs 122,309; non-filer Rs 133,809.

Rate: fetch USD→PKR once a day from the fawazahmed0 currency API (CC0) via jsDelivr with the Cloudflare Pages mirror as fallback; store in `settings`. Offline, use the last stored rate, else the bundled rate. The user can edit the rate. Label: "Asli tax PSID wale din ke FBR rate par banta hai."

UI: model picker (from the phones list) or a USD slider $10–$2,000 with a numeric field; breakdown bar (regulatory duty / sales tax / customs duty / income tax / levy); a tip when the value sits within $40 of the $500 line; the 120-day free temporary registration for overseas visitors explained as a note, not a mode.

Disclaimer on the screen: "Andaza hai. Final amount DIRBS/WeBOC par." Mark three items in code as provisional: the $100–200 levy (sources say Rs 200, 300 or 600), the non-filer doubling, and the feature-phone income tax.

### 5.7 Phones (prices)

Bundled `assets/data/phones.json`, about 150 popular models: `id, brand, model, variant, fbrValueUsd, pricePkr, priceDate, releaseYear, image` (3D-styled device thumbnails or brand-coloured placeholder). Each row shows PKR price plus computed passport and CNIC tax. Header shows "Prices updated: <date>"; we refresh the file with each app release. Prices are curated by hand; we do not scrape price sites.

### 5.8 News

Feeds bundled in `assets/data/feeds.json`, each with `id, name, url, enabled, filterKeywords`:

- ProPakistani `https://propakistani.pk/category/tech-and-telecom/feed/`
- PhoneWorld `https://www.phoneworld.com.pk/tag/pta/feed/`, `/category/news/devices/feed/`
- TechJuice `https://www.techjuice.pk/category/mobile/feed/`
- Express Tribune `https://tribune.com.pk/feed/technology`
- Dawn `https://www.dawn.com/feeds/tech`

Parse RSS with the `xml` package, tolerate two-digit years in `pubDate`, pull thumbnails from `enclosure`, `media:content` or the first `<img>` in the description. Keep items that match keywords (PTA, mobile, phone, tax, iPhone, Samsung, Infinix, Vivo, Oppo, Xiaomi, Tecno, DIRBS, IMEI) for broad feeds. Deduplicate by normalised title. Cache 30 min in `news_cache`.

Show headline, source, relative time and thumbnail only; never the article text. Tap opens the article in the in-app browser (`url_launcher` `inAppBrowserView`). Settings lists sources with toggles.

### 5.9 History, notes, batch, share

- Every completed check writes a `CheckRecord`; history updates from a Drift stream.
- Notes: free text up to 200 characters ("Ali bhai ka phone, 25k").
- Batch: a named list of IMEIs scanned continuously; "Sab check karein" runs tax lookups through the 3 s queue with per-row progress; each row opens its own PTA sheet on tap. Batch results save to history grouped under the batch name.
- Share card: a 1080×1350 image rendered from a widget via `RepaintBoundary.toImage`, shared with `share_plus` (WhatsApp appears in the system sheet). It shows the status, model, masked IMEI, checked time, optional shop name from settings and an "Approved Hai? app" footer. It never shows the full IMEI.

## 6. Architecture

LayerX folder pattern (as in `antibott-app`), Riverpod 3 for state, Drift for storage.

```
lib/
  main.dart                         ProviderScope, error zones, DB open, preload sounds
  app/
    app_widget.dart                 MaterialApp.router, themes, scaffold messenger key
    config/                         app_colors, app_text_styles, app_tokens (space, radii, motion),
                                    app_theme, app_routes, app_strings, app_assets, app_urls
    custom_widgets/
      buttons/                      Pressable, PrimaryButton, GhostButton, IconDisc
      navigation/                   AppNavBar, ScanDisc
      surfaces/                     HeroCard, AppCard, Tile3D, StatusHero, Float3D (bob + gyro tilt)
      feedback/                     AppHud, EmptyView, ErrorView, OfflineBadge, BilloRefreshIndicator
      snackbars/                    AppSnackbar (+ String extensions)
      mascot/                       Billo (layered vector), BilloMood, BilloSpeech
      animations/                   app_animations (reveal, pop, AnimatedCount, Shake, PulseDot, Skeleton,
                                    ProgressRing, StatusLine), StampDrop, Confetti, SonarRings, LiquidIndicator
      inputs/                       ImeiField, ModeSegmented, ValueSlider
    mvvm/
      model/                        imei.dart, duty_result.dart, pta_status.dart, check_record.dart,
                                    tax_slab.dart, tax_breakdown.dart, phone.dart, news_item.dart, failure.dart
      view/<feature>/               splash, welcome, shell, home, scan, pta_sheet, result, calculator,
                                    phones, news, history, batch, share, guide, settings
      view_model/<feature>/         one Notifier/AsyncNotifier per feature
    repository/
      apis/                         weboc_api.dart, dirbs_bridge.dart, news_api.dart, fx_api.dart
      localdb/                      app_database.dart (Drift), tables, daos, seed_loader.dart
      check_repository.dart         cache-first duty, status save, history streams
      tax_repository.dart           slabs + calculator
      phones_repository.dart
      news_repository.dart
    services/                       sound_service, haptic_service, share_card_service, barcode_service,
                                    ocr_service, imei_validator, connectivity_service, log_service, request_queue
```

### Ported from AntiBott

Copy these files from `/Users/umairhashmi/StudioProjects/Antobott/antibott-app/lib/app/` and adapt colours, names and copy. Keep their public APIs so the patterns stay familiar:

| AntiBott file | Becomes | Changes |
|---|---|---|
| `config/app_tokens.dart` | same | none to `Motion`, `Space`, `Radii`, `Elevation` |
| `config/app_colors.dart` (`AppPalette` ThemeExtension, `context.palette`, `Tone`) | same | cobalt palette and status tones from §2 |
| `custom_widgets/navigation/app_navigation.dart` | same | 4 tabs + Scan, liquid indicator, breathing scan disc, hide on scroll; drop the desktop sidebar |
| `custom_widgets/buttons/pressable.dart` | same | add optional sound tick via `SoundService` |
| `custom_widgets/animations/app_animations.dart` | same | rupee `AnimatedCount`; drop `RadarScope` |
| `custom_widgets/illustrations/hero_object.dart` (float/tilt logic) | `custom_widgets/surfaces/float_3d.dart` | wraps Fluent 3D PNGs and Billo; gyro tilt instead of pointer tilt |
| `custom_widgets/snackbars/app_snackbar.dart` | same | warning tone, sound, dedupe |
| `custom_widgets/feedback/app_hud.dart`, `states.dart` | same | Billo moods in empty/error states |
| `mvvm/view/shell/app_shell.dart` | same | compact + rail layouts only; no keyboard shortcuts |
| `mvvm/view/splash/splash_view.dart` | same | Billo instead of the radar logo |
| `config/app_routes.dart` page builders `_fade`, `_tab`, `_slide`, `_rise` | same | routes from §4 |
| `services/haptic_service.dart` | same | none |

Rules:

- Views read state only through view models; view models call repositories; repositories call APIs and the DB. No layer skips one.
- Repositories return `Result<T, Failure>` (sealed); they never throw to view models.
- Providers live next to the thing they provide; services are app-wide providers overridden in tests.

### Drift schema

| Table | Columns |
|---|---|
| `checks` | id, imei, batchId?, dutyStatus, totalPkr?, totalText?, deviceJson?, ptaStatus?, ptaMessage?, ptaCheckedAt?, note?, createdAt, updatedAt |
| `batches` | id, name, createdAt |
| `duty_cache` | imei (pk), payloadJson, fetchedAt |
| `news_cache` | id (hash of link), feedId, title, link, imageUrl?, publishedAt, fetchedAt |
| `settings` | key (pk), value |

Seed JSON (`tax_slabs.json`, `phones.json`, `feeds.json`) loads from assets at start-up into memory; settings override feed toggles.

### Packages

`flutter_riverpod`, `go_router`, `drift` + `drift_flutter` (dev: `drift_dev`, `build_runner`), `http`, `html`, `xml`, `webview_flutter`, `mobile_scanner`, `google_mlkit_text_recognition`, `camera`, `image_picker`, `permission_handler`, `flutter_animate`, `flutter_svg`, `audioplayers`, `share_plus`, `url_launcher`, `path_provider`, `intl`, `connectivity_plus`, `lucide_icons_flutter`, `sensors_plus` (gyro tilt), `flutter_native_splash` (dev). Dev also: `flutter_lints`, `layerx_generator`, `integration_test`, `mocktail`. Pin exact versions in the implementation plan after checking pub.dev.

## 7. Experience

### 7.1 Billo

A layered vector widget (head, ears, eyes, pupils, patch, body, tail, collar, bell, lens) with parts animated in code:

| Mood | Motion |
|---|---|
| idle | breathing scale 1.0↔1.02 over 3 s, blink every 3–5 s, tail sway, lens glint every 6 s |
| thinking | lens sweeps left-right, eyes follow |
| happy | hop, eyes become arcs, sparkles |
| worried | ears droop, sweat drop slides |
| shocked | fur puff (scale 1.08), pupils shrink |
| sleepy | eyes closed, "z" bubbles |

Wrap Billo in `RepaintBoundary`; pause animations when off screen. Final 3D renders can replace the vector later without changing call sites.

### 7.2 Splash

Native splash (`flutter_native_splash`): cobalt with the white wordmark mark. Then the Flutter splash, modelled on AntiBott's `SplashView`: Billo fades in over 260 ms and springs from 0.6 to 1 over 640 ms (`Motion.spring`) while three sonar rings ripple out from him (2.6 s loop, hairline, fading); the lens glint sweeps; the wordmark fades and rises 10 px at 380 ms; the tagline fades at 620 ms; the footer "Sab kuch aap ke phone par" fades at 800 ms; the jingle plays. `Future.wait` runs the DB/seed bootstrap alongside a 1.5 s floor (300 ms under reduce motion). Tap to skip.

### 7.3 Motion system (AntiBott parity, then beyond)

Copy AntiBott's `Motion` tokens (`antibott-app/lib/app/config/app_tokens.dart`) unchanged:

| Token | Value |
|---|---|
| `instant` / `fast` / `base` / `slow` | 110 / 180 / 260 / 380 ms |
| `reveal` / `page` | 520 / 420 ms |
| `stagger` | 45 ms between siblings (index clamped to 14) |
| `standard` | `Curves.easeOutCubic` |
| `emphasized` | `Cubic(0.16, 1, 0.3, 1)` (expo-out) |
| `inOut` | `Cubic(0.65, 0, 0.35, 1)` |
| `spring` | `Cubic(0.34, 1.4, 0.64, 1)` (soft overshoot) |

`Motion.reduced(context)` reads the OS reduce-motion flag; every animation below checks it and falls back to the end state.

Port AntiBott's animation kit (`custom_widgets/animations/app_animations.dart`) and keep its API:

- `widget.reveal(context, index:)`: fade-in + 14 px upward drift, staggered. Every list, card stack and section on every screen enters this way.
- `widget.pop(context)`: spring scale 0.6 → 1 for badges, chips, ticks and the scan confirmation chip.
- `StaggeredColumn`, `FadeSlideIn`, `SpringIn` wrappers.
- `AnimatedCount`: tabular count-up with `emphasized`, 900 ms. Extend it to rupee formatting (`Rs 98,674`) for every money figure.
- `Shake(trigger:)`: horizontal shake for an invalid IMEI or a rejected paste.
- `PulseDot`: breathing dot for "live" states (news refreshing, batch running).
- `Skeleton`: opacity pulse 1 → 0.45 (no shimmer), used for every loading placeholder.
- `ProgressRing`: batch progress and WeBOC wait.
- `StatusLine`: `AnimatedSwitcher` caption that slides up for changing status text ("WeBOC se tax la rahe hain…" → "PTA status ka intezar…").
- `Pressable` (`custom_widgets/buttons/pressable.dart`): every tappable surface; `AnimatedScale` to 0.97 (nav discs 0.88, scan disc 0.9) with `Motion.fast`, a selection haptic, no ink splash, a 3.5% highlight wash.

Port AntiBott's `HeroObject` behaviour for every 3D icon and Billo: idle bob (2.2% of size) plus micro-rotation (0.014 rad) on a 5.6 s loop with a per-object phase so nothing moves in lock-step; `RepaintBoundary`; static in lists.

Page transitions, from AntiBott's `app_routes.dart`:

| Builder | Use | Motion |
|---|---|---|
| `_fade` | splash, onboarding, result | fade + scale 0.985 → 1, `page` duration |
| `_tab` | the five tab roots | cross-fade, `base` |
| `_slide` | pushed detail pages | platform `MaterialPage` (Cupertino swipe-back on iOS) |
| `_rise` | scanner, batch, share card | fullscreen dialog, fade + slide up from 6%, `emphasized` |

Beyond AntiBott (the "level up"):

1. **Liquid nav indicator.** One ink disc slides between tabs with `spring` instead of each disc fading in place; it stretches 12% horizontally mid-flight and settles. Icons tween colour (`textTertiary` → `onInverse`) and scale 0.94 → 1.
2. **Breathing Scan disc.** AntiBott's splash sonar painter, shrunk: two hairline rings swell out of the Scan disc every 2.6 s while the user is on Home with an empty IMEI field; tapping fires a one-shot ring burst and the `_rise` transition.
3. **Hide on scroll.** The pill slides away while the user scrolls down a long list and returns on scroll up or at the top.
4. **Gyro tilt.** The home hero card, Billo and the 3D tiles lean up to ±4° with the phone (`sensors_plus`, low-pass filtered, 30 Hz), like AntiBott's pointer tilt but driven by the device. Off under reduce motion and on low-RAM devices.
5. **Scanner lock-on.** The guide frame's corners animate to the detected barcode or text block bounds, a mint laser line sweeps while searching, and the found IMEI chip `pop`s in with a beep.
6. **Result sequence.** `_fade` in → status hero scales from 0.92 with `spring` → stamp drops (scale 1.6 → 1, −8°, 2-cycle shake, dust particles) with thud + haptic → sonar ring from the stamp → `AnimatedCount` on the tax → cards `reveal` in order → Billo plays the mood → confetti on Approved only.
7. **Pull to refresh with Billo.** News and history use a custom indicator: Billo's lens follows the pull distance and spins while refreshing.
8. **Slider ticks.** The calculator slider gives a selection haptic and a soft tick sound at each slab boundary and snaps the breakdown bar with `spring`.

Loading uses `Skeleton` placeholders and `StatusLine`, never a bare spinner. Wait-without-a-button actions (clearing history, exporting logs, batch start) use AntiBott's `AppHud.run`: an overlay card that appears after 150 ms, stays at least 500 ms and holds taps.

### 7.4 Sound and haptics

Own synthesized WAV files (generated by a script in `tool/`, so we own them), 44.1 kHz mono, ≤ 400 ms except the jingle, loudness-matched:

`tap`, `scan_beep`, `success_chime`, `warning_tone`, `error_buzz`, `stamp_thud`, `share_whoosh`, `refresh_pop`, `splash_jingle` (~1.2 s).

`SoundService` preloads all clips at start-up and plays them in low-latency mode. iOS audio session = ambient, so the app never stops the user's music and stays silent with the ring switch off. Settings toggles for sound and haptics. No background music.

Haptics: light on taps, medium on scan confirm, success/warning/error notification patterns on results.

### 7.5 Performance budgets

Cold start to interactive home ≤ 2 s on a mid-range Android; 60 fps on scroll and animations (120 fps where supported); scan confirmation ≤ 1 s from frame-in; APK size target ≤ 40 MB per ABI. Disable backdrop blur on devices reporting low RAM.

### 7.6 Navbar behaviour

| Element | Behaviour |
|---|---|
| Item disc | 48 px `Pressable` (pressed scale 0.88), `Tooltip` with the label, semantics label (with badge count when present) |
| Selected state | the liquid ink disc (§7.3 item 1) sits under the selected item; ink = `ink` in light, white in dark; icon colour `onInverse` |
| Unselected icon | `textTertiary`, 22 px Lucide, scale 0.94 |
| Badge | 10 px cobalt dot with a 2 px `surfaceRaised` ring, top-right, enters with `pop` (History shows it after a batch finishes) |
| Scan disc | 58 px cobalt circle, `onCobalt` scan icon 25 px, cobalt shadow (34% alpha, blur 12, y 3), breathing rings (§7.3 item 2), opens `/scan` with `_rise` |
| Re-tap | tapping the current tab scrolls it to the top (`goBranch(i, initialLocation: true)`) |
| Pushed pages | pill slides down and fades, `IgnorePointer` while hidden, real safe-area inset passed down so content doesn't keep phantom padding |
| Tablet (≥ 640 px) | AntiBott's `AppRail`: 84 px icon rail with the Scan disc on top |

## 8. Errors and states

`Failure` (sealed): `noInternet`, `timeout`, `server(code)`, `siteChanged` (parse failure), `notFound`, `rateLimited`, `captchaCancelled`, `webViewFailed`, `cameraDenied`, `unknown`.

Every async screen renders four states: loading (`Skeleton` blocks + thinking Billo + `StatusLine`), content (`reveal` stagger), empty (sleepy Billo + CTA), error (worried Billo + message + "Dobara try karein").

Snackbars go through AntiBott's `AppSnackbar` (`custom_widgets/snackbars/app_snackbar.dart`), ported: a floating ink toast (ink in light mode, raised surface in dark), one at a time (`hideCurrentSnackBar` first), 16 px side margins above the nav pill, swipe down to dismiss, optional action such as Undo, and the `'Saved'.showSuccess()` / `.showError()` / `.showInfo()` string extensions so view models need no `BuildContext`. Tones: success, info, warning, error, each with its icon, sound and haptic; identical messages within 3 s are dropped.

Copy (what happened, then what to do):

| Failure | Message |
|---|---|
| noInternet | "Internet nahi mil raha. Connection check karke dobara try karein." |
| timeout | "Sarkari site der laga rahi hai. Thori der baad try karein." |
| siteChanged | "WeBOC ka page badal gaya lagta hai. Hum jaldi theek karenge." |
| notFound | "WeBOC par is IMEI ka record nahi mila." |
| rateLimited | "Bohat tez checks ho rahe hain. 3 second ruk kar try karein." |
| captchaCancelled | "PTA check adhoora reh gaya. SMS 8484 se bhi check kar sakte hain." |
| webViewFailed | "PTA site nahi khul rahi. SMS 8484 ya PTA DVS app try karein." |
| cameraDenied | "IMEI scan karne ke liye camera chahiye. Settings mein ijazat dein." |

Offline: show the last cached result with an "Purana result · 2 ghante pehle" badge.

Crashes: `FlutterError.onError` and `PlatformDispatcher.instance.onError` log to a rotating local file (`log_service`, 1 MB × 3). Settings → "Masla report karein" shares the log file through the share sheet.

## 9. Testing

### 9.1 Unit

- IMEI validator and OCR normaliser: valid/invalid Luhn, 14/16-digit rejection, spaced and labelled input, confusable characters, dual IMEI lines, MEID/S/N ignored.
- WeBOC parser against `samples/weboc_found.html` and `samples/weboc_not_found.html`, plus a mutated page (missing total → `siteChanged`).
- DIRBS script output parser and status mapper, including "non-compliant" before "compliant" and the "NON COMPLAINT" misspelling.
- Tax calculator: the golden iPhone 16 Pro case and every slab boundary ($30, $30.01, $100, $200, $350, $500, $500.01, $700, $700.01).
- RSS parser: ProPakistani, PhoneWorld, TechJuice and Tribune fixtures (two-digit year).
- Request queue spacing and duty cache expiry (with `clock`/`fake_async`).

### 9.2 Widget

Each screen in its four states; navbar selection and scan disc; stamp animation end state; text scale 1.6 without overflow; dark theme golden snapshots for home and result.

### 9.3 Thirty user journeys (integration tests)

`integration_test/journeys/` holds one test per persona, run against faked network (`MockClient` for WeBOC/RSS/FX, a fake DIRBS bridge returning canned messages) and a fresh in-memory DB. Each test scripts the journey through the real UI and asserts the outcome.

| # | Persona | Journey and expected outcome |
|---|---|---|
| 1 | First-time buyer | Onboarding → types valid IMEI → tax shown → PTA approved → saved to history |
| 2 | OLX buyer at meet-up | Scans box barcode → PTA cloned → red stamp, complaint guidance shown |
| 3 | Hall Road shopkeeper | Batch-scans 20 boxes → queue spaces requests ≥ 3 s → all rows resolve |
| 4 | Shopkeeper sharing | Result → share card with shop name → masked IMEI on the card |
| 5 | Overseas Pakistani (iPhone) | Calculator passport vs CNIC → numbers match golden values |
| 6 | Student on budget phone | $95 phone → $30–100 slab totals correct |
| 7 | Buyer near $500 | $498 vs $505 → cliff tip appears |
| 8 | Owner whose SIM stopped | PTA non-compliant → "BLOCK HOGA" → register guide opens |
| 9 | User with typo | 15 digits failing Luhn → inline hint; tapping Check shows the error and makes no network call |
| 10 | User pasting text | Pastes "IMEI1: 35-693803-564380-9" → cleaned and valid |
| 11 | Dual-SIM box | OCR finds IMEI1 and IMEI2 → both chips → checks both |
| 12 | Dim shop lighting | Torch toggles; OCR needs 3 matching frames before accepting |
| 13 | Screenshot sender | Gallery image of `*#06#` → confirm step → result |
| 14 | Camera denied | Permission denied → inline card → manual entry works |
| 15 | No internet | Check offline → noInternet snackbar; cached result shows with badge |
| 16 | Slow WeBOC | Timeout → timeout message → retry succeeds |
| 17 | WeBOC changed | Missing total → siteChanged message, logged |
| 18 | WeBOC Error.aspx | First POST errors → auto-retry once → success |
| 19 | IMEI unknown to WeBOC | notFound → calculator offered |
| 20 | Captcha quitter | Closes DIRBS sheet → captchaCancelled → SMS 8484 option works |
| 21 | DIRBS down | WebView error → PTA DVS app link offered |
| 22 | Unknown PTA wording | Unmapped message → grey card with full message |
| 23 | Repeat checker | Same IMEI twice in 24 h → second from cache, no network call |
| 24 | Note taker | Adds note → finds it via history search |
| 25 | History cleaner | Swipe-deletes a record → undo snackbar restores it |
| 26 | News reader | News tab → filtered PTA headlines → opens in-app browser |
| 27 | Source picker | Disables Dawn in settings → Dawn items disappear |
| 28 | Elderly user | Text scale 1.6 → home, result and calculator without overflow |
| 29 | Silent-mode user | Sound off → no audio calls; haptics still fire |
| 30 | Night user | System dark mode → dark theme everywhere, contrast AA |

### 9.4 Gates

`flutter analyze` with zero issues; all unit, widget and journey tests green; an opt-in live smoke test (`tool/smoke_weboc.dart`) that hits WeBOC once with `356938035643809`; a manual DIRBS check on a real device before each release.

## 10. Compliance and privacy

- Google Play: complete the Government apps declaration; put source links (weboc.gov.pk, dirbs.pta.gov.pk) and "Not affiliated with PTA, FBR or Pakistan Customs" in the listing; no "Official".
- In-app: the same disclaimer on onboarding, every result and settings.
- Privacy: all data stays on the device; no analytics, no accounts, no tracking. The privacy policy and store labels say "no data collected". IMEIs go only to WeBOC and DIRBS at the user's request.
- News: headline, source, time, thumbnail and link only; per-source switch to drop a source quickly. Seek written permission from publishers before any marketing push.
- PTA terms limit DIRBS use to personal, non-commercial purposes; the app only opens the site for the user, which keeps each check the user's own.

## 11. Milestones

1. Foundation: project, theme, tokens, fonts, core widgets, navbar shell, Billo, splash, onboarding.
2. Core check: validator, WeBOC API, DIRBS sheet, result screen, Drift, history.
3. Scanner: barcode, OCR, gallery, batch.
4. Money: tax calculator, phones list.
5. Content and sharing: news, share card, guide, settings.
6. Polish: SFX generation and wiring, haptics, motion pass, dark theme, performance pass.
7. Tests: unit, widget, 30 journeys, gates.

## 12. Risks and open items

- Tax figures come from secondary reporting (official SRO texts unread). Three items are provisional (§5.6). Re-verify against DIRBS/WeBOC before release and after each budget (1 July).
- FBR values for the newest flagships (iPhone 17, Galaxy S25/S26) are unpublished; the phones list marks such values as estimates.
- DIRBS wording is verified only for "cloned"; collect real messages for the other statuses before release.
- WeBOC may change its HTML or block heavy traffic; parsing failures surface as `siteChanged` and need an app update (no remote config by design).
- Bundled prices age between releases; the "updated" date makes that visible.
- Final Billo 3D art and Fluent icon selection happen during milestone 1 and 6.
- A trademark search for "Approved Hai?" is outside this spec.
