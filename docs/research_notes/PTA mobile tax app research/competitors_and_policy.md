# Competitor Landscape and Store Policy: PTA IMEI Check / PTA Mobile Tax Apps (Pakistan, Dec 2026)

Method note: Google Play data was pulled on 2026-12-03 from the Pakistan storefront (`hl=en&gl=PK`) by downloading each public listing page and its search-results page. App Store data came from Apple's public iTunes Search API (`country=pk`) and the App Store web page. AppBrain returned HTTP 403, so its numbers are not used except where noted. Play shows install *bands* (for example "50K+"), not exact counts. Review quotes are verbatim from the listing pages, which show only the 3 "most relevant" reviews, so they are illustrative, not a full sample.

---

## 1. Top apps for "PTA check", "IMEI check Pakistan", "PTA tax calculator", "DIRBS" (Google Play and App Store)

### Takeaway
The field is thin and split. The official PTA **DVS** app (1M+ installs, 4.5 stars on Android, 2.4 stars on iOS, no Android update since Feb 2025) leads IMEI checking. The only polished third-party IMEI app is **PTA IMEI Checker - Pakistan** by GreenLogic (50K+, 4.6 stars, launched Apr 2026). The PTA *tax-calculator* niche is weak: every dedicated app has 1K-10K installs, few or no ratings, and stale "2025 slab" claims. No app found combines a trustworthy IMEI check, an up-to-date tax calculator, PTA-status-aware phone prices, and good design.

### Cited Findings

**A. Official / government apps (the benchmark users compare against)**

| App | Developer | Installs | Rating | Last update | Key features | Monetization |
|---|---|---|---|---|---|---|
| DVS (Android) | Pakistan Telecommunication Authority - PTA | 1M+ | 4.5 (1.4K reviews) | Feb 27, 2025 | Manual IMEI entry or barcode scan; 3 statuses (PTA-Approved / Non-PTA / Not Approved); English and Urdu; no login; Communication category | Free, no ads listed — [Play](https://play.google.com/store/apps/details?id=pk.gov.dirbs.dvs_public_pta&hl=en&gl=PK) |
| PTA DVS (iOS) | Pakistan Telecommunication Authority | n/a | 2.4 (161 ratings) | Released 2024-11-21; current version dated 2024-11-22 (no update since) | Compliant / Non-compliant / Blocked; scanner; EN/UR; 22.9 MB | Free — [iTunes API](https://itunes.apple.com/search?term=DIRBS&country=pk&entity=software), [App Store](https://apps.apple.com/pk/app/pta-dvs/id6737221141) |
| PTA CMS (Android) | Pakistan Telecommunication Authority - PTA | 1M+ | 3.3 (5.41K reviews) | Aug 27, 2026 | Complaint registration, including "mobile registration/ DIRBS" and stolen-handset/IMEI complaints; tracking; Government badge on listing | Free — [Play](https://play.google.com/store/apps/details?id=pk.gov.pta.cms&hl=en&gl=PK) |
| PTA CMS (iOS) | Pakistan Telecommunication Authority | n/a | 2.99 (115) | 2026-09-10 | same | Free — [iTunes API](https://itunes.apple.com/search?term=DIRBS&country=pk&entity=software) |

- PTA's own guidance says to check device status only through the DIRBS website, an SMS of the IMEI to 8484, or "the official Device Verification App" on Google Play and the App Store. This came in a Dec 2023 warning about phishing messages that falsely claimed links to DIRBS — [ProPakistani, Dec 22 2023](https://propakistani.pk/2023/12/22/pta-warns-public-against-fake-dirbs-messages-that-hack-accounts/); [PTA DIRBS launch page](https://www.pta.gov.pk/category/device-identification-registration-and-blocking-system-dirbs-launched-at-pta-12229828-2023-06-01).

**B. Third-party PTA / DIRBS IMEI checkers**

| App | Developer | Installs | Rating | Last update | Key features | Monetization |
|---|---|---|---|---|---|---|
| PTA IMEI Checker - Pakistan (Android) | GREENLOGIC INNOVATIONS LTD (listed as "GREEN IT SERVICES", Sahiwal) | 50K+ | 4.6 (99 reviews) | Sep 30, 2026 | DIRBS/DVS check; camera barcode scan; dual IMEI (SIM1/SIM2/eSIM); compare two IMEIs; 3 home-screen widgets; on-device history with PIN/biometric lock; shareable result cards; buyer checklist; EN/UR; dark mode. States "We do not run our own IMEI server — checks go to official PTA / DIRBS endpoints" | "Contains ads" (AdMob) + "In-app purchases" (Premium removes ads) — [Play](https://play.google.com/store/apps/details?id=com.imeichecker.dirbs.mza&hl=en&gl=PK) |
| PTA IMEI Checker - Pakistan (iOS) | GREENLOGIC INNOVATIONS LTD | n/a | 4.44 (36) | Released 2026-04-16; updated 2026-09-30 | same | Free — [iTunes API](https://itunes.apple.com/search?term=DIRBS&country=pk&entity=software) |

- AppBrain's search snippet put the Android app on Play since April 2026 with 10,000+ installs. That figure is older than the 50K+ Play now shows — [AppBrain](https://www.appbrain.com/app/pta-imei-checker-pakistan/com.imeichecker.dirbs.mza) (page fetch blocked, 403).
- GreenLogic publishes a portfolio of government-data "checker" apps: SIM & CNIC INFO, Traffic E-Challan Checker, Vehicle Verification Pakistan, Prize Bond Checker – Pakistan, and PakJobs — [Play](https://play.google.com/store/apps/details?id=com.imeichecker.dirbs.mza&hl=en&gl=PK). Its iOS Vehicle Verification Pakistan app was released 2026-09-29 (4.8 stars, 10 ratings) — [iTunes API](https://itunes.apple.com/search?term=mobile%20tax%20Pakistan&country=pk&entity=software).

**C. PTA mobile-tax calculators**

| App | Developer | Installs | Rating | Last update | Key features | Monetization |
|---|---|---|---|---|---|---|
| PTA Tax Calculator Mobile Tax | Iconic101 (Rizwan Ali) | 1K+ | none shown | Sep 7, 2026 | Estimate; Passport vs CNIC; brand list (iPhone, Samsung, Xiaomi, Oppo, Vivo, Infinix, Tecno, Pixel); recent calculations; offline; "English and Urdu-friendly"; long disclaimer plus DIRBS link | Contains ads; free — [Play](https://play.google.com/store/apps/details?id=com.ptataxcalculator.app&hl=en&gl=PK) |
| Tax Calculator.PK | AlBurraq Technologies (dev: Muhammad Awais Amir) | 10K+ | 2.6 (51 reviews) | Jul 6, 2026 | Salary tax, income tax, PTA mobile tax; lists 6 official FBR/PTA/DIRBS source URLs; Finance category | Contains ads — [Play](https://play.google.com/store/apps/details?id=alburraq.taxcalculatorpk&hl=en&gl=PK) |
| Tax Calculator.PK (iOS) | Muhammad Hassan | n/a | 3.67 (3) | 2026-07-07 | Salary + PTA tax + filing (per listing) | Free — [iTunes API](https://itunes.apple.com/search?term=mobile%20tax%20Pakistan&country=pk&entity=software); a search summary says the listing cites FY 2024-25 — [App Store](https://apps.apple.com/pk/app/tax-calculator-pk/id6739707197) |
| Mobile Tax Calculator (package `com.ptamobiletaxcalculator`) | Chekku Tech (Abdul Qadeer, Faisalabad) | 5K+ | none shown | Sep 11, 2025 | C&F-value-based estimate; Passport vs CNIC; "Based on publicly available 2025 FBR & PTA tax slabs"; links to DIRBS, FBR, WeBOC | Free; no ads label — [Play](https://play.google.com/store/apps/details?id=com.ptamobiletaxcalculator&hl=en&gl=PK) |
| PTA Mobile Tax Calculator | Griphens Technologies (Islamabad) | 1K+ | none shown | Apr 14, 2026 ("Initial release") | Same feature set; body says "latest PTA & FBR tax slabs (2025)" but the short description says "(2026)"; Lifestyle category | Free; no ads label — [Play](https://play.google.com/store/apps/details?id=com.griphens.ptamobiletaxcalculator&hl=en&gl=PK) |
| PTA Mobile Tax Calculator (iOS) | Techvion Pty Ltd | n/a | 0 ratings | Released 2026-04-07 | Tax estimate | Free — [iTunes API](https://itunes.apple.com/search?term=DIRBS&country=pk&entity=software) |

**D. Adjacent income-tax / FBR tools (compete for "tax calculator Pakistan" searches, mostly without PTA tax)**

| App | Developer | Installs | Rating | Last update | Notes | Monetization |
|---|---|---|---|---|---|---|
| Pak Income Tax Tools 2026-27 | Infomania Dev | 5K+ | 4.9 (112) | Jul 14, 2026 | Broad suite: salary, business, freelancer (s.154A), property (236K/236C), vehicle, reverse calculators, FX converter, compliance calendar and reminders, task manager. No PTA mobile tax listed | Ads + IAP — [Play](https://play.google.com/store/apps/details?id=com.faco.paktaxcalculator&hl=en&gl=PK) |
| Tax Calculator & ATL Status | MAH Technologies | 10K+ | 4.6 (158) | Oct 4, 2023 | FBR filer (ATL) status + tax calculator; stale | Ads — [Play](https://play.google.com/store/apps/details?id=com.mahfission.fbrfilerchecker&hl=en&gl=PK) |
| Pakistan Tax Calculator – Tipu | Techmeel / Tipu Associates | 100+ | 4.9 (14) | Sep 12, 2026 | Backed by a tax consultancy; tax years 2024-2027; no login; "100% free" | Free, no ads — [Play](https://play.google.com/store/apps/details?id=com.techmeel.tipuassociatestaxcalculator&hl=en&gl=PK) |
| PakTax Toolkit | Sami_Khan | 10+ | none | Aug 2, 2026 | Offline-first; PDF reports; separate "OFFICIAL GOVERNMENT INFORMATION SOURCE" section | Free — [Play](https://play.google.com/store/apps/details?id=com.paktax.toolkit&hl=en&gl=PK) |
| Tax Calculator Pakistan | Droid Clics | 100+ | none | Sep 21, 2025 | Income tax only, FY2015-16 to 2025-26 | Ads — [Play](https://play.google.com/store/apps/details?id=com.rungpk.taxcalculatorpakistan&hl=en&gl=PK) |
| Tax Asaan (iOS) | Federal Board of Revenue | n/a | 2.67 (275) | 2026-10-07 | Official FBR taxpayer app (not a PTA calculator) | Free — [iTunes API](https://itunes.apple.com/search?term=mobile%20tax%20Pakistan&country=pk&entity=software) |
| Takhmeena: Income Tax & Solar (iOS) | Muhammad Ubaid | n/a | 0 | Released 2026-07-10 | Income tax and solar estimator | Free — [iTunes API](https://itunes.apple.com/search?term=PTA%20tax&country=pk&entity=software) |

**E. Generic/global IMEI apps that rank for "IMEI Pakistan" but do NOT check PTA status**

| App | Developer | Installs | Rating | Last update | Notes | Monetization |
|---|---|---|---|---|---|---|
| Mobile Imei Status Checker App | NCAP SOLUTIONS LLP (Surat, India) | 1M+ | 4.8 (19.1K) | Sep 15, 2026 | Global blacklist / GSX paid reports, carrier unlocks; has a trailer video | Ads + IAP — [Play](https://play.google.com/store/apps/details?id=com.sim.imei.status.checker&hl=en&gl=PK) |
| IMEI Info Checker Lookup Tool | IMEI.info (Poland) | 500K+ | 4.2 (1.51K) | Sep 5, 2025 | Device specs from the IMEI; no registration status | — [Play](https://play.google.com/store/apps/details?id=com.gsmcenter.imeiinfo&hl=en&gl=PK) |
| IMEI Verified | Five Star king (Bangladesh) | 10K+ | 5.0 (38) | Sep 28, 2025 | IMEI vault with cloud backup (not a status check) | IAP — [Play](https://play.google.com/store/apps/details?id=com.my.IMEI.Verified.App&hl=en&gl=PK) |
| IMEI Registration Check | Mask Software (Türkiye) | 1K+ | none | Sep 3, 2026 | Luhn + TAC make/model; Turkish focus | Ads — [Play](https://play.google.com/store/apps/details?id=com.mask.imeisorgu&hl=en&gl=PK) |

**F. Mobile-price apps (the "prices" adjacency)**

| App | Developer | Installs | Rating | Last update | Notes |
|---|---|---|---|---|---|
| What Mobile Prices Pakistan | Zero One Logics | 1M+ | 4.3 (11.1K) | Sep 21, 2026 | Prices, specs, compare, price-change alerts; ads — [Play](https://play.google.com/store/apps/details?id=pk.com.whatmobile.whatmobile&hl=en&gl=PK) |
| Priceoye Online Mobile Shop | Priceoye | 1M+ | 4.6 (40.1K) | Nov 11, 2026 | E-commerce, installments — [Play](https://play.google.com/store/apps/details?id=com.priceoye.app&hl=en&gl=PK) |
| Mobile Prices in Pakistan | TECHNOMENTOR | 50K+ | 3.6 (256) | Dec 10, 2023 | Price comparison across stores; stale; ads — [Play](https://play.google.com/store/apps/details?id=com.technomentor.mobilepricesinpakistan&hl=en&gl=PK) |
| Whats A Mobile Prices Pakistan | Bilal Abrar Corporation | 1K+ | 4.9 (42) | Apr 29, 2026 | Prices/specs — [Play](https://play.google.com/store/apps/details?id=com.whats.a.mobile&hl=en&gl=PK) |
| Mehfoz: Buy & Sell Used Phones (iOS) | FASTLY (Private) Limited | n/a | 5.0 (14) | Released 2026-07-22, updated 2026-11-29 | Used-phone marketplace; surfaces for "PTA" searches on iOS — [iTunes API](https://itunes.apple.com/search?term=PTA&country=pk&entity=software) |

- Play PK search results for "PTA", "DIRBS", "PTA tax", "non PTA", and "PTA mobile registration" all show DVS, PTA CMS, and GreenLogic at the top. After them come only Iconic101, Griphens, and Chekku Tech, then unrelated apps such as banks, CamScanner, and inDrive. This suggests few relevant apps are indexed — [Play search "DIRBS"](https://play.google.com/store/search?q=DIRBS&c=apps&hl=en&gl=PK); [Play search "PTA tax"](https://play.google.com/store/search?q=PTA%20tax&c=apps&hl=en&gl=PK); [Play search "IMEI check Pakistan DIRBS"](https://play.google.com/store/search?q=IMEI%20check%20Pakistan%20DIRBS&c=apps&gl=PK&hl=en).
- Web calculators also compete for the same queries. These include UrduPoint's PTA Tax Calculator (shows rates "in force since 1 July 2026" per search summary), paktaxcalculator.pk, taxcalculator.pk, and ptataxcalculator.online — [UrduPoint](https://www.urdupoint.com/mobile/pta-tax-calculator.html); [taxcalculator.pk](https://taxcalculator.pk/blog/check-imei-status-via-sms-or-app/); [ptataxcalculator.online](https://ptataxcalculator.online/how-to-check-mobile-pta-approved-or-not/).

### Inferences
- No dedicated PTA tax calculator has meaningful traction (all 1K-10K installs, at most 51 ratings). The category is open for a quality entrant. The IMEI-check category has a strong official incumbent, DVS, and one serious third-party rival, GreenLogic.
- GreenLogic is the direct competitor to watch. It ships fast (Apr 2026 launch, 50K+ by Sep 2026), is on both stores, already has Premium/ads-removal, widgets, and share cards, and runs a "Pakistan govt-data checker" portfolio. It has **no tax calculator and no prices**, though, and its main reported failure is the backend ("Unable to verify IMEI").
- The official DVS app has a major gap on iOS: 2.4 stars, crashes on scan, no update since Nov 2024. iPhones are also the phones that carry the highest PTA tax. A reliable, well-designed iOS app is a clear opening.
- The relevant Play search results are short. That fits Play enforcing its government-information and impersonation policies on this niche, but it is not proven; see Gaps.

### Gaps
- Exact install counts, revenue, and MAU are not public. Play shows only bands, and AppBrain/Sensor Tower data could not be fetched (403).
- I could not confirm whether larger PTA-tax apps from 2021-2024 (often cited in blogs) were removed by Google or the developers. Play's current search does not show them.
- App Store search ranking order inside the App Store app was not observable. The iTunes API order is an approximation.
- I found no ProPakistani coverage in 2025-2026 reviewing third-party PTA tax / IMEI apps specifically.

---

## 2. What users complain about in reviews

### Takeaway
The biggest complaints are reliability: backend or "unable to verify" errors, crashes on IMEI scan (official iOS app), and apps that do not actually show PTA registration status. Next come stale or incomplete data (old slabs, missing brands, outdated status lists) and dark patterns (forced installs, off-store update prompts). Ad overload matters too, and "no ads" is explicitly praised. Overseas users cannot check status because the official services work only inside Pakistan.

### Cited Findings
**Backend failures / "doesn't work"**
- GreenLogic PTA IMEI Checker: "Not recommended. Always says 'Unable to verify IMEI currently. Please try again later.'" (Jun 7 2026). Also "poor app, doesn't work, don't waste time." (Sep 10 2026). The developer replied with boilerplate "Please update your app" — [Play](https://play.google.com/store/apps/details?id=com.imeichecker.dirbs.mza&hl=en&gl=PK).
- PTA CMS: "Pathetic app. Not working for 2 months, always shows 'Some error occurred'" (Nov 10 2026). Also: "Their website as well as mobile app both are showing same error … 'Error due to technical problem'" (Oct 30 2026) — [Play](https://play.google.com/store/apps/details?id=pk.gov.pta.cms&hl=en&gl=PK).

**Crashes (official iOS DVS)**
- "when ever i try to scan imei it scans but the app just crash or shut down" (iPhone 16 review). "Whenever I enter or scan the Imei number it would crash." Also "Auto closes the app after I entered the IME number" — [App Store, PTA DVS](https://apps.apple.com/pk/app/pta-dvs/id6737221141).

**Overseas / geo-restriction**
- "This application works only in Pakistan and the PTA website also works only in Pakistan. How can people from other countries check their mobile and device?" (Nov 22 2026) — [Play, DVS](https://play.google.com/store/apps/details?id=pk.gov.dirbs.dvs_public_pta&hl=en&gl=PK).

**Registration process pain (not the IMEI check itself)**
- "too much difficulties for mobile registration and temporary registration and account recovery also." (Dec 6 2025, 89 found helpful) — [Play, DVS](https://play.google.com/store/apps/details?id=pk.gov.dirbs.dvs_public_pta&hl=en&gl=PK).
- PTA CMS stolen-phone flow: the system "requires an OTP to be sent to the very number that has been stolen" (Oct 20 2026) — [Play, PTA CMS](https://play.google.com/store/apps/details?id=pk.gov.pta.cms&hl=en&gl=PK).

**App does not do what users downloaded it for (PTA status)**
- IMEI.info: "It does not show whether the mobile is registered or not, which was the main reason I downloaded it." (Jul 7 2025, 34 found helpful) — [Play](https://play.google.com/store/apps/details?id=com.gsmcenter.imeiinfo&hl=en&gl=PK).
- IMEI Verified: "This App providing By Wrong Information,and Not Matching App Content" (Sep 24 2025) — [Play](https://play.google.com/store/apps/details?id=com.my.IMEI.Verified.App&hl=en&gl=PK).

**Wrong / stale / incomplete data**
- Tax Calculator.PK: "does not include pta tax calculator … Vivo phones are missing." (Jul 12 2025) — [Play](https://play.google.com/store/apps/details?id=alburraq.taxcalculatorpk&hl=en&gl=PK).
- Tax Calculator & ATL Status: "The income tax status is not updated on this app, therefore it gives inaccurate information." (May 2022). Last update Oct 2023 — [Play](https://play.google.com/store/apps/details?id=com.mahfission.fbrfilerchecker&hl=en&gl=PK).
- Mobile Prices in Pakistan: "prices of all products are invalid" (2018). Last update Dec 2023 — [Play](https://play.google.com/store/apps/details?id=com.technomentor.mobilepricesinpakistan&hl=en&gl=PK).
- What Mobile: "Please delete all irrelevant Brands and Models which are not available in Pakistani market" (Nov 9 2026) — [Play](https://play.google.com/store/apps/details?id=pk.com.whatmobile.whatmobile&hl=en&gl=PK).
- Listings still claim "2025" slabs: Chekku Tech ("Based on publicly available 2025 FBR & PTA tax slabs", last updated Sep 2025) and Griphens ("(2025)" in the body, "(2026)" in the short description) — [Chekku](https://play.google.com/store/apps/details?id=com.ptamobiletaxcalculator&hl=en&gl=PK); [Griphens](https://play.google.com/store/apps/details?id=com.griphens.ptamobiletaxcalculator&hl=en&gl=PK).

**Dark patterns / trust**
- Tax Calculator.PK's website forced users to the app: "Was trying to use the website but this app was forced in my face. Shameful tactics." (Jul 15 2025, 18 found helpful). The developer later removed the "forceful installation" — [Play](https://play.google.com/store/apps/details?id=alburraq.taxcalculatorpk&hl=en&gl=PK).
- IMEI.info: "unsafe - tries to trick you into loading an update from outside the play store." (Aug 19 2026) — [Play](https://play.google.com/store/apps/details?id=com.gsmcenter.imeiinfo&hl=en&gl=PK).

**Ads overload**
- NCAP IMEI Status Checker: "the ads are some of the worst I have ever seen … every time you go to a different page YOU WILL WATCH the ads" (Sep 2023, 124 found helpful) — [Play](https://play.google.com/store/apps/details?id=com.sim.imei.status.checker&hl=en&gl=PK).
- Conversely, DVS is praised for being ad-free: "very easy and fast … check IMEI Number without Any ads" (Jun 16 2026, 49 found helpful) — [Play](https://play.google.com/store/apps/details?id=pk.gov.dirbs.dvs_public_pta&hl=en&gl=PK).

**Captcha**
- The only captcha complaint found was about an order-tracking page in NCAP's paid flow: "The captcha does not always load" (Oct 2024) — [Play](https://play.google.com/store/apps/details?id=com.sim.imei.status.checker&hl=en&gl=PK).

### Inferences
- **Reliability is the product.** For an IMEI checker, one "unable to verify" error destroys trust, since GreenLogic depends on live PTA endpoints. A premium app should show the source status ("DIRBS reachable / down"), retry automatically, and fall back to SMS 8484 (pre-filled) or the official website.
- **Freshness is the product** for the tax calculator. Show "Slabs effective from <date>, last verified <date>" with a link to the FBR/PTA source, and update the data remotely rather than through app releases. This directly answers the "2025 slabs" staleness.
- **Overseas Pakistanis** (travelers bringing phones) are underserved by the geo-restricted official services, and calculator listings already target them. Any live-check feature for them would need a compliant server-side approach. Its feasibility and terms-of-use are unverified (see Gaps).
- Being ad-light or ad-free is a differentiator. Users explicitly value "no ads" in this utility category.
- Several small apps show signs of seeded reviews. IMEI Verified has two near-identical 5-star reviews on Sep 27 2025, and Whats A Mobile has three near-identical long reviews on May 21-22 2026 ([IMEI Verified](https://play.google.com/store/apps/details?id=com.my.IMEI.Verified.App&hl=en&gl=PK); [Whats A Mobile](https://play.google.com/store/apps/details?id=com.whats.a.mobile&hl=en&gl=PK)). Their ratings should not be read as quality signals.

### Gaps
- No reviews found that specifically say "wrong PTA tax amount" or "ugly UI". The tax-calculator apps have too few reviews (0-51) for this signal to show.
- No source found on whether DIRBS/DVS endpoints have rate limits, captchas, or terms prohibiting third-party automated queries. This matters for building an IMEI check.
- iOS reviews for GreenLogic and full review lists could not be retrieved (the App Store RSS feed returned 0 entries).

---

## 3. What the top-rated apps do well

### Takeaway
Winners are fast, free to try, need no login, support Urdu, scan the barcode instead of making users type 15 digits, and make sharing or proof easy. The best third-party app (GreenLogic) adds dual-IMEI, compare, widgets, shareable result cards, and a buyer checklist, and frames itself around the "buying a used phone" moment.

### Cited Findings
- DVS: no login ("There is no Login Functionality in App"), barcode scanner "minimizes human errors during input", real-time API, English/Urdu toggle, no ads, three plain-language statuses. Result: 4.5 stars and 1M+ installs — [Play](https://play.google.com/store/apps/details?id=pk.gov.dirbs.dvs_public_pta&hl=en&gl=PK).
- GreenLogic: positioned around purchase decisions ("Verify any phone … before you buy"; "Check a used or imported phone before you pay"). Features include dual IMEI and eSIM, compare two IMEIs, home-screen widgets ("PTA glance, last IMEI check, and buyer card"), shareable result card for seller or buyer, buyer checklist, history with PIN or biometric lock, dark mode, and EN/UR. Privacy note: "IMEI history stays on this device". A clear disclaimer links to dirbs.pta.gov.pk and pta.gov.pk. The developer replies to reviews. Result: 4.6 stars, 50K+ in about 6 months, on both stores — [Play](https://play.google.com/store/apps/details?id=com.imeichecker.dirbs.mza&hl=en&gl=PK); [iTunes API](https://itunes.apple.com/search?term=DIRBS&country=pk&entity=software).
- NCAP IMEI Status Checker (4.8 stars, 19.1K reviews, 1M+): trailer video on the listing, "free sample reports", paid deep reports through IAP. Users accept paying for reports that arrive fast — [Play](https://play.google.com/store/apps/details?id=com.sim.imei.status.checker&hl=en&gl=PK).
- Pak Income Tax Tools 2026-27 (4.9 stars, 112): breadth (about 15 calculators), multi-year support, offline, compliance calendar and reminders, a "Regularly updated with the latest Finance Act amendments" promise. Monetized with ads + IAP — [Play](https://play.google.com/store/apps/details?id=com.faco.paktaxcalculator&hl=en&gl=PK).
- Pakistan Tax Calculator – Tipu (4.9 stars): credibility from a named tax consultancy, "no login required", "100% free", "No data collected or shared" — [Play](https://play.google.com/store/apps/details?id=com.techmeel.tipuassociatestaxcalculator&hl=en&gl=PK).
- PakTax Toolkit: offline-first, PDF reports that include "applied tax slabs, formulas, estimated tax amounts, dates, and disclaimers". This is a transparency pattern worth copying for a tax breakdown — [Play](https://play.google.com/store/apps/details?id=com.paktax.toolkit&hl=en&gl=PK).
- What Mobile (4.3 stars, 11.1K, 1M+): price-change and new-launch alerts, compare, frequent updates ("Updated for Android 16") — [Play](https://play.google.com/store/apps/details?id=pk.com.whatmobile.whatmobile&hl=en&gl=PK).

### Inferences
- Table stakes for a premium entrant: barcode/OCR scan, dual IMEI, no login, EN/UR, dark mode, shareable result card, offline tax calculator, and a visible source/disclaimer.
- Room to differentiate: (1) one flow from "Is it PTA-approved?" to "If not, what will it cost to register (Passport vs CNIC)?" to "What's the price with or without PTA?"; (2) transparent tax breakdowns with the effective date and source; (3) proactive alerts when slabs change; (4) a status-page style reliability indicator; (5) a polished iOS experience where the official app is weakest.

### Gaps
- No public retention or conversion data for any competitor, and no evidence on what share of GreenLogic users buy Premium.

---

## 4. Names and words already heavily used, plus "PTA" name and logo risk

### Takeaway
"PTA", "IMEI Checker", "Tax Calculator", "Mobile Tax Calculator", and "Mobile Prices Pakistan" are saturated and generic. "PTA" alone is also globally ambiguous (tennis, healthcare, parent-teacher, physiotherapy-exam apps). Google Play policy bans implying government affiliation, using national emblems, or copying an entity's logo, and bans "Official" in a title without rights. A distinctive brand name with "PTA" only as a descriptive keyword (plus a disclaimer) is the low-risk route.

### Cited Findings
**Titles already in use (Play PK / App Store PK, Dec 2026)**
- "PTA IMEI Checker - Pakistan" (GreenLogic, both stores) — [Play](https://play.google.com/store/apps/details?id=com.imeichecker.dirbs.mza&hl=en&gl=PK).
- "PTA Tax Calculator Mobile Tax" (Iconic101); its listing calls the product "PTA Tax Calculator Pakistan" — [Play](https://play.google.com/store/apps/details?id=com.ptataxcalculator.app&hl=en&gl=PK).
- "PTA Mobile Tax Calculator" (Griphens on Android; Techvion on iOS) — [Play](https://play.google.com/store/apps/details?id=com.griphens.ptamobiletaxcalculator&hl=en&gl=PK); [iTunes API](https://itunes.apple.com/search?term=DIRBS&country=pk&entity=software).
- "Mobile Tax Calculator" (Chekku Tech; package `com.ptamobiletaxcalculator`) — [Play](https://play.google.com/store/apps/details?id=com.ptamobiletaxcalculator&hl=en&gl=PK).
- "Tax Calculator.PK", "Tax Calculator Pakistan", "Pakistan Tax Calculator – Tipu", "Pakistan Tax Calculator 2023", "Income Tax Calculator Pakistan" (Griphens), "Pak Income Tax Tools", "PakTax Toolkit" — [Play search "PTA tax calculator"](https://play.google.com/store/search?q=PTA%20tax%20calculator&c=apps&gl=PK&hl=en); [Alpha](https://play.google.com/store/apps/details?id=com.alphasoftwares.paktaxcal&hl=en&gl=PK); [Griphens portfolio](https://play.google.com/store/apps/details?id=com.griphens.ptamobiletaxcalculator&hl=en&gl=PK).
- IMEI: "IMEI Info Checker Lookup Tool", "Mobile Imei Status Checker App", "IMEI Registration Check", "IMEI Verified", "IMEI Checker: Find Device info" — [Play search "IMEI check Pakistan DIRBS"](https://play.google.com/store/search?q=IMEI%20check%20Pakistan%20DIRBS&c=apps&gl=PK&hl=en).
- Prices: "What Mobile Prices Pakistan", "Mobile Prices in Pakistan", "Whats A Mobile Prices Pakistan" — [What Mobile](https://play.google.com/store/apps/details?id=pk.com.whatmobile.whatmobile&hl=en&gl=PK); [Technomentor](https://play.google.com/store/apps/details?id=com.technomentor.mobilepricesinpakistan&hl=en&gl=PK); [Whats A Mobile](https://play.google.com/store/apps/details?id=com.whats.a.mobile&hl=en&gl=PK).
- Official names to avoid copying: "DVS", "PTA DVS", "PTA CMS", "DIRBS" (PTA), "Tax Asaan" (FBR), "Pak Identity" (NADRA), "PAK App" (NITB) — [DVS](https://play.google.com/store/apps/details?id=pk.gov.dirbs.dvs_public_pta&hl=en&gl=PK); [iTunes API](https://itunes.apple.com/search?term=DIRBS&country=pk&entity=software).
- Urdu-word names already taken in adjacent spaces: "Tasdeeq Pakistan" (shows in Play "IMEI check Pakistan" results, 4.5 stars), "Takhmeena" (iOS tax estimator), "Mehfoz" (iOS used-phone marketplace) — [Play search](https://play.google.com/store/search?q=IMEI%20check%20Pakistan%20DIRBS&c=apps&gl=PK&hl=en); [iTunes API "PTA tax"](https://itunes.apple.com/search?term=PTA%20tax&country=pk&entity=software); [iTunes API "PTA"](https://itunes.apple.com/search?term=PTA&country=pk&entity=software).
- "PTA" globally collides with unrelated apps: PTActiv / "PTA" (Italian tennis-court booking, 10K+ on Play PK), PTA Care (Vietnamese telehealth), PTAP - Immigration Help (Mexico/US), PTA NEWS (India), NPTE "PT & PTA" exam prep, Miley PTA, National PTA Events — [PTActiv](https://play.google.com/store/apps/details?id=com.ptactive.pta&hl=en&gl=PK); [PTA Care](https://play.google.com/store/apps/details?id=com.ptacare.app&hl=en&gl=PK); [PTAP](https://play.google.com/store/apps/details?id=com.coderebels.ptapmain&hl=en&gl=PK); [PTA NEWS](https://play.google.com/store/apps/details?id=com.mtmlttgi.PTA_NEWS&hl=en&gl=PK); [iTunes API "PTA"](https://itunes.apple.com/search?term=PTA&country=pk&entity=software).

**Policy limits on using "PTA", "Official", logos, emblems**
- Impersonation policy: violations include "The app is using a national emblem and misleading users into believing it is affiliated with government"; "The app is copying the logo of a business entity to falsely suggest it is an official app of the business"; "App titles and icons that are so similar to those of existing products or services that users may be misled"; "Developers that falsely imply a relationship to another company / developer / entity / organization." It also advises: "Don't falsely imply an affiliation or relationship with another company, developer, entity, or organization." — [Google Play Impersonation policy](https://support.google.com/googleplay/android-developer/answer/9888374?hl=en).
- Misleading Claims: "you cannot use 'Official' in a title without the necessary rights"; violations include "Apps that falsely claim to be the official app of an established entity"; advice includes "Don't impersonate other apps, brands, or government entities." — [Google Play Misleading Claims / Deceptive Behavior](https://support.google.com/googleplay/android-developer/answer/9887877).
- Several live competitors use "PTA" descriptively in the title with a prominent non-affiliation disclaimer and are published: GreenLogic, Iconic101, Griphens — [GreenLogic](https://play.google.com/store/apps/details?id=com.imeichecker.dirbs.mza&hl=en&gl=PK); [Iconic101](https://play.google.com/store/apps/details?id=com.ptataxcalculator.app&hl=en&gl=PK); [Griphens](https://play.google.com/store/apps/details?id=com.griphens.ptamobiletaxcalculator&hl=en&gl=PK).
- Chekku Tech's live description contains leftover editing notes. They say phrases like "FBR & PTA Approved Rates" and "official 2025 tax slabs" "were removed since your app is unofficial", and that "Disclaimers are now prominent — placed at the very top AND bottom" — [Play](https://play.google.com/store/apps/details?id=com.ptamobiletaxcalculator&hl=en&gl=PK).
- One competitor heads its disclaimer "OFFICIAL DISCLAIMER" while being unofficial. The wording is risky, though the listing is live — [GreenLogic Play](https://play.google.com/store/apps/details?id=com.imeichecker.dirbs.mza&hl=en&gl=PK).

### Inferences
- Chekku Tech's leftover notes strongly suggest its listing was rejected or flagged under Play's government/misleading-claims rules for "approved" or "official" wording. Treat "approved rates", "official slabs", the PTA logo, the PTA green/crescent styling, and the Pakistan emblem as forbidden in the icon, screenshots, and copy.
- Recommended naming approach: a distinctive, ownable brand word followed by a descriptive subtitle that may include "PTA" as a keyword. Example pattern: "<Brand>: PTA Tax & IMEI Check". Avoid "PTA" as the leading word of the brand; it is generic, already crowded, globally ambiguous, and closest to implying affiliation.
- Avoid names built on "Checker", "Calculator", "DVS", "DIRBS", "Tasdeeq", "Takhmeena", or "Mehfoz" (already used nearby).

### Gaps
- I found no source on whether "PTA" or the PTA logo is registered with Pakistan's IPO-Pakistan trademark registry, and no PTA statement on third-party apps using its name. A trademark search at IPO-Pakistan is recommended before launch.
- No public data on how many PTA-named apps Google has removed.

---

## 5. Google Play policy for apps providing government information (exact wording and listing/app requirements)

### Takeaway
Play's "Requirements for apps that communicate government information" sits under the Misleading Claims policy. A non-affiliated app must (1) be transparent about its sources, with source links that let users verify (for Pakistan, practically pta.gov.pk, dirbs.pta.gov.pk, fbr.gov.pk); (2) make clear it does not represent a government entity; and (3) put these "easy-to-see" sources in the description and store listing. Since Jan 31, 2023, developers must also complete the **Government apps declaration** on the App content page in Play Console.

### Cited Findings
- Non-affiliated apps "must be transparent about the sources of this information". Developers should "Make it clear that the app doesn't represent a government or political entity" and "Include easy-to-see information sources in your app's description and store listing page." — [Play Help: Requirements for apps that communicate government information](https://support.google.com/googleplay/android-developer/answer/9514050?hl=en).
- Sources should let users verify the information. The page's examples are a URL or contact information on a government domain (".gov" for the US, ".go.jp" for Japan). By analogy, Pakistani sources would be ".gov.pk" domains (this analogy is my inference) — [Play Help 9514050](https://support.google.com/googleplay/android-developer/answer/9514050?authuser=0).
- "As of January 31, 2023 … developers must complete the Government apps declaration on the App content page" in Play Console. The page ties this declaration to eligible apps receiving official endorsement — [Play Help 9514050](https://support.google.com/googleplay/android-developer/answer/9514050?hl=en).
- The page itself says it does not explicitly require an *in-app* disclaimer; it specifies the description/store listing — [Play Help 9514050](https://support.google.com/googleplay/android-developer/answer/9514050?hl=en).
- The Misleading Claims policy prohibits "false or misleading information or claims, including in the description, title, icon, and screenshots". Its examples include apps that "falsely claim affiliation with a government entity" or claim "to provide or facilitate government services for which they are not properly authorized." Its advice: "Ensure your app's title, icon and description accurately reflect its actual functionality." — [Play Help 9887877](https://support.google.com/googleplay/android-developer/answer/9887877).
- Example of how compliant competitors phrase it: GreenLogic says it "is an unofficial, independent app. It is not affiliated with, endorsed by, or connected to the Pakistan Telecommunication Authority (PTA), DIRBS, DVS, or any government agency", then lists "Official DIRBS: https://dirbs.pta.gov.pk" and "Official PTA: https://pta.gov.pk" — [Play](https://play.google.com/store/apps/details?id=com.imeichecker.dirbs.mza&hl=en&gl=PK).
- Tax Calculator.PK leads its description with "Disclaimer: This is an independent, non-government application…" and lists specific source URLs, including the FBR page `https://www.fbr.gov.pk/mobile-devices-regularization-dirbs/51149/131261` — [Play](https://play.google.com/store/apps/details?id=alburraq.taxcalculatorpk&hl=en&gl=PK).
- Pattern: Iconic101 adds a separate "🔗 Official Information Source" block pointing to `https://dirbs.pta.gov.pk/`. PakTax Toolkit adds an "OFFICIAL GOVERNMENT INFORMATION SOURCE" section naming the exact FBR page and tax year — [Iconic101](https://play.google.com/store/apps/details?id=com.ptataxcalculator.app&hl=en&gl=PK); [PakTax Toolkit](https://play.google.com/store/apps/details?id=com.paktax.toolkit&hl=en&gl=PK).

### Inferences
- Practical compliance checklist for the new app:
  1. Put a disclaimer in the first lines of the Play description ("independent, not affiliated with PTA, FBR, Pakistan Customs, or the Government of Pakistan").
  2. Add a "Sources" block with exact .gov.pk URLs: dirbs.pta.gov.pk, pta.gov.pk, the FBR mobile-devices-regularization DIRBS page, and the relevant Finance Act or SRO.
  3. Repeat the disclaimer and sources in-app (onboarding, About, and under every result). This goes beyond Play's stated minimum but is what reviewers and users expect.
  4. Never use "Official", "Approved", the PTA/FBR logos, or the state emblem in the title, icon, or screenshots.
  5. Complete the Government apps declaration in Play Console (declare "not a government app").
  6. Label results as "estimate" for tax and "as reported by DIRBS at <time>" for IMEI.
- Apple's App Store Review Guidelines have similar rules (for example on impersonation and regulated services), but they were not researched here.

### Gaps
- I did not retrieve the full verbatim page text; quotes are from fetched excerpts. Re-check the live Policy Center text before writing listing copy. The exact current name of the Play Console declaration screen should be confirmed in Console.
- Apple App Store guideline wording for government-information apps was not covered.
- I found no evidence of a 2024-2026 *new* Play rule beyond the 2019 clarification and the 2023 declaration requirement. If a newer update exists, it did not surface in search.

---

## 6. Pakistani consumer-app naming patterns that work

### Takeaway
Successful Pakistani consumer brands use short, pronounceable Urdu/English blends that signal a benefit: Sada-Pay ("simple"), Easy-paisa ("easy money"), and Bykea (a bike pun). Urdu-first products such as Bykea became household verbs. The government side uses "Asaan" (easy), "Pak", and "Sahulat" (convenience), so those words feel quasi-official and should be avoided for an unofficial app.

### Cited Findings
- SadaPay: "he named his upcoming product SadaPay ('sada' means 'simple' in Urdu)" — [ProPakistani, Apr 17 2020](https://propakistani.pk/2020/04/17/this-us-entrepreneur-wants-to-disrupt-international-payments-in-pakistan/).
- Bykea: the app has offered Urdu for years. The founder is reported to say the brand "is now widely used as a verb for bike taxi and 30-minute deliveries" (via search excerpt) — [Dawn](https://www.dawn.com/news/1423552); [TechCrunch](https://techcrunch.com/2020/01/31/how-bykea-is-winning-pakistans-ride-hailing-and-delivery-market).
- Easypaisa was founded in 2009 by Telenor Microfinance Bank as a USSD money-transfer service. The name's origin was not explained in the sources found — [Wikipedia/Wikiwand](https://wikiwand.com/en/articles/Easypaisa).
- Government apps use Urdu benefit words: "Tax Asaan" (FBR), "PRA Sahulat", "Pak Identity" (NADRA), "PAK App" (NITB) — [iTunes API](https://itunes.apple.com/search?term=mobile%20tax%20Pakistan&country=pk&entity=software); [iTunes API "DIRBS"](https://itunes.apple.com/search?term=DIRBS&country=pk&entity=software).
- Recent indie apps also use Urdu words: "Takhmeena" (tax/solar estimator, iOS 2026) and "Mehfoz" (used-phone marketplace, iOS 2026) — [iTunes API "PTA tax"](https://itunes.apple.com/search?term=PTA%20tax&country=pk&entity=software); [iTunes API "PTA"](https://itunes.apple.com/search?term=PTA&country=pk&entity=software).
- PriceOye's Roman-Urdu marketing taglines ("CHECK Karo, PAY Karo - Open Parcel Delivery") show the Urdu-English code-mixing used by top Pakistani consumer apps (4.6 stars, 40.1K reviews, 1M+) — [Play](https://play.google.com/store/apps/details?id=com.priceoye.app&hl=en&gl=PK).

### Inferences
- Patterns worth copying: (a) a Roman-Urdu benefit word plus a short English word (Sada+Pay, Easy+paisa); (b) a single coined, phonetic word that can become a verb (Bykea); (c) Roman-Urdu code-mixed taglines ("Check karo, phir khareedo"). From general Urdu knowledge (not sourced above): paisa = money, asaan = easy, takhmeena = estimate, mehfooz = safe, tasdeeq = verification, sahulat = convenience.
- Candidate directions that avoid collisions (verify availability before use): coined words or blends around safety and clarity, such as "pakka" (sure/confirmed), "asli" (genuine), or "saaf" (clear), paired with "phone" or "check". Avoid "Asaan", "Sahulat", and "Pak" prefixes, which feel governmental, and avoid "Tasdeeq", "Takhmeena", and "Mehfoz", which are already used in adjacent apps.

### Gaps
- No authoritative etymology found for Daraz, Bykea, or Easypaisa. The meanings above are general-knowledge inferences, not sourced.
- No Pakistani research found on which naming styles convert better in Play/App Store search (keyword-heavy vs brandable). ASO benchmarks for PK were not found.
- Store, domain, and trademark availability for any candidate name was not checked.
