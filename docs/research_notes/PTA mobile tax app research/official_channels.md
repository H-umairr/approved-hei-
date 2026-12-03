# Official and Public Data Channels for PTA/DIRBS Status, Customs Duty, and Type-Approved Models (Pakistan, as of 3 Dec 2026)

Notes on method: Pages were fetched on 3 Dec 2026. Items marked "(observed)" are direct checks of the live page or endpoint made that day, at a trivial rate and with no captcha involved. Items marked "(search snippet)" come from search-engine summaries of PDFs that would not fetch because of a server header error on pta.gov.pk PDFs, so treat their wording as approximate. Status-message wording is given as short key phrases, not full reproductions.

## 1. Does PTA offer an official API, partner program, or bulk access for DIRBS IMEI checks? What are the official apps?

### Takeaway
No public API, partner program, or bulk/commercial IMEI-*check* access exists for consumers or third parties. PTA documents only four consumer channels: the dirbs.pta.gov.pk web form (with reCAPTCHA), SMS to 8484, the "PTA DVS" app (Android and iOS), and USSD *8484# (registration only). The current official app is **PTA DVS** ("DIRBS Pakistan"). Its Android package is `pk.gov.dirbs.dvs_public_pta` and its iOS id is `id6737221141`. It only checks status. Registration and PSID/payment happen on the DRS portal, *8484#, or bank and wallet apps. The only bulk route found is a CSV IMEI upload for commercial importers seeking whitelisting, not for status lookup.

### Cited Findings
- The DIRBS FAQ lists the consumer channels as SMS 8484, the website, and the DVS/DIRBS app on Google Play and the Apple App Store. It says nothing about an API, bulk checks, or partner access. — [DIRBS FAQs](https://dirbs.pta.gov.pk/faqs)
- The dirbs.pta.gov.pk home page links the Google Play app with id `pk.gov.dirbs.dvs_public_pta` and shows a QR code. It also links "Know Individual Mobile Duties Via FBR" to the WeBOC MobileDeviceDutyInformation page. (observed) — [dirbs.pta.gov.pk](https://dirbs.pta.gov.pk/)
- PTA's Type Approval page footer links both stores: Apple `https://apps.apple.com/pk/app/pta-dvs/id6737221141` and Google Play `id=pk.gov.dirbs.dvs_public_pta`. — [PTA Type Approval page](https://pta.gov.pk/category/type-approval-3302477-2023-05-30)
- App Store listing details:
  - Title "PTA DVS", subtitle "DIRBS Pakistan", seller Pakistan Telecommunication Authority, free, Utilities category.
  - Rated 2.4/5 from 161 ratings; 22.9 MB; iOS 12.0+; English and Urdu.
  - Checks an IMEI against the PTA database by manual entry or built-in scanner. Results are described as "Compliant", "Non-compliant", or "Blocked".
  - The privacy label says no data is collected (not verified by Apple).
  — [App Store: PTA DVS](https://apps.apple.com/pk/app/pta-dvs/id6737221141)
- The Google Play page for `pk.gov.dirbs.dvs_public_pta` exists with page title "DVS - Apps on Google Play". Developer, install count, and other details could not be extracted. (observed) — [Google Play: DVS](https://play.google.com/store/apps/details?id=pk.gov.dirbs.dvs_public_pta&hl=en)
- The older or third-party-quoted package id `pk.gov.dirbs.dvspublic` returns HTTP 404 on Google Play, so it is obsolete or wrong. (observed) — [Google Play 404](https://play.google.com/store/apps/details?id=pk.gov.dirbs.dvspublic&hl=en)
- An APKPure third-party mirror of `pk.gov.dirbs.dvs_public_pta` describes it as follows (unofficial mirror, so the details may be stale):
  - Version 1.0, about 11.9 MB, Android 7.0+.
  - IMEI entry or barcode scan, with no login.
  - Results grouped as "PTA-Approved" or "Non-PTA".
  — [APKPure DVS](https://apkpure.net/dvs/pk.gov.dirbs.dvs_public_pta)
- A 2019 listing named the app "Device Verification System (DVS) – DIRBS Pakistan" on Google Play. — [Zameen blog, 2019](https://www.zameen.com/blog/government-apps-pakistan.html)
- Older PTA press pages refer to an Android-only "DIRBS android mobile application". — [PTA: DIRBS launched](https://pta.gov.pk/category/device-identification-registration-and-blocking-system-dirbs-launched-at-pta-12229828-2023-06-01)
- A 22 Dec 2023 PTA advisory names the official platforms:
  - dirbs.pta.gov.pk, SMS 8484, and the "PTA DVS" app on Google Play and the App Store for device status.
  - complaint.pta.gov.pk, the "PTA CMS" app, and helpline 0800-55055 for complaints.
  - It warns that phishing links falsely claim a DIRBS affiliation.
  — [PTA press release, 22 Dec 2023](https://pta.gov.pk/category/pta-cautions-public-on-deceptive-links-urges-public-vigilance-use-of-official-platforms-for-services-345516644-2024-07-04)
- A separate official iOS app, "PTA CMS" (id1561023794), is for complaints, including mobile registration/DIRBS and stolen-handset/IMEI complaints. It is not an IMEI status checker. — [App Store: PTA CMS](https://apps.apple.com/pk/app/pta-cms/id1561023794)
- Commercial importers file through the DIRBS portal and submit IMEI lists as CSV. IMEIs are whitelisted only after PTA verifies a device sample. This is an import-compliance workflow, not a lookup API. (search snippet) — [PTA Commercial COC procedure PDF, 27 Sep 2024](https://pta.gov.pk/assets/media/2024-10-07-FinalCommercial-COC_27Sep2024.pdf)
- Qualcomm open-sourced the DIRBS software platform in Sept 2018, at github.com/dirbs, and said it was deployed in Pakistan. The code is public, but PTA's production instance and data are not exposed. — [Qualcomm press release, Sept 2018](https://www.qualcomm.com/news/releases/2018/09/qualcomm-technologies-inc-shares-dirbs-software-platform-address); [DIRBS-Core fork README](https://github.com/yasirz/DIRBS-Core)
- A PTA temporary-registration FAQ (Jul 2025) mentions checking status "via web at dvs.pta.gov.pk" (search snippet). However, `dvs.pta.gov.pk` did not resolve in DNS on 3 Dec 2026 (observed). — [PTA temp-reg FAQs PDF, 23 Jul 2025](https://www.pta.gov.pk/assets/media/2025-07-23-temp-reg-FAQs.pdf)

### Inferences
- A consumer app has no sanctioned machine interface for DIRBS status. The legitimate integrations are:
  - Deep-link or hand off to the PTA DVS app (store links above).
  - Open dirbs.pta.gov.pk in a browser or webview so the user solves the reCAPTCHA.
  - Pre-fill an SMS intent to 8484 with the IMEI. The user sends it and pays the operator SMS charge.
- Store descriptions show the DVS app's features are limited to status lookup. Nothing indicates PSID generation, tax payment, or registration inside DVS. Those stay on DRS (dirbs.pta.gov.pk/drs), *8484#, and bank or wallet apps.

### Gaps
- Developer name, install count, and update date for the Google Play DVS listing could not be extracted, since the Play page content was truncated.
- No document describes an MoU, partner program, or API for marketplaces or retailers (e.g., OLX, Daraz). None was found.
- No App Store version or update date was shown in the fetched listing.

## 2. Exact DIRBS status messages and categories (for precise mapping)

### Takeaway
The official FAQ defines five reply types, shared by DVS and 8484: **Compliant (PTA Approved/Registered)**, **Valid (GSMA valid, not approved or registered by PTA)**, **Non-Compliant (will be blocked)**, **Blocked (reported stolen/lost/misused)**, and **Fraudulent activity (to be blocked on a given date)**. The iOS app condenses results to Compliant / Non-compliant / Blocked. An app should key on these phrases case-insensitively and tolerate the misspelling "NON COMPLAINT" seen by users.

### Cited Findings
- Reply types and key phrases from the DIRBS FAQ (placeholders shown as xxxxxxxxxxxxxxx):
  - **Compliant**: key phrase "is compliant (PTA Approved/Registered)". The reply includes model and brand, lists associated IMEIs, and adds a buy/sell "at your own risk" caution.
  - **GSMA Valid**: key phrase "is valid, not Approved/Registered by PTA". The user is told to register and pay FBR duties/taxes within 60 days of first local use.
  - **Non-Compliant**: key phrase "is non-compliant", followed by a statement that the device will be blocked, tied to first use on a Pakistani network.
  - **Stolen**: key phrase "is blocked (Reported Stolen/Lost/Misused to PTA)".
  - **Fraudulent Activity**: the IMEI was reported or identified under fraudulent activity and will be blocked on a stated date (format 202x-xx-xx). The user must submit justification via the CMS portal.
  - Dual-SIM users are told to check both IMEIs.
  — [DIRBS FAQs](https://dirbs.pta.gov.pk/faqs)
- Ufone's DIRBS page (undated legacy content on a site with a 2026 footer) gives the reply variants as:
  - Compliant (PTA Approved)
  - Non-Compliant
  - Valid but not PTA approved
  - Observed non-compliant as of 15 Jan 2019
  It also notes that devices first seen after 15 Jan 2019 would be blocked within 60 days.
  — [Ufone Device Identification](https://www.ufone.com/device-Identification)
- In Phase 1 (to 1 Dec 2018) there were four 8484 responses: Compliant, Non-Compliant (to be paired with the SIM in use), Valid (not PTA approved), and Stolen. The replies were **in Urdu** at that time. (dated 28 Nov 2018) — [PhoneWorld](https://www.phoneworld.com.pk/8484-sms-responses-phase-1/)
- "Valid IMEI" means GSMA-approved but not PTA-approved. "Invalid IMEI" means neither GSMA- nor PTA-approved. (search snippet) — [ProPakistani](https://propakistani.pk/?p=204977)
- iOS PTA DVS results are "Compliant", "Non-compliant", or "Blocked". — [App Store: PTA DVS](https://apps.apple.com/pk/app/pta-dvs/id6737221141)
- The Android DVS (mirror description) groups results as "PTA-Approved" or "Non-PTA". — [APKPure DVS](https://apkpure.net/dvs/pk.gov.dirbs.dvs_public_pta)
- Users report lag between channels. In one case an SMS said the device was approved while the website still showed "NON COMPLAINT" (sic), and a reply suggested rechecking after a few days. — [Samsung Community thread](https://r2.community.samsung.com/t5/Galaxy-S/Offical-PTA-approved/td-p/18407621)
- Users report blocks for "Grey Traffic" (misuse), which fits the Blocked/Misused and Fraudulent categories. — [Apple Community thread](https://discussions.apple.com/thread/256113612)
- Temporarily registered devices (overseas or foreign visitors) have their IMEIs suspended when the 120-day stay lapses. — [FBR press release](https://fbr.gov.pk/pr/fbr-to-facilitate-temporary-registration-of-o/173441)
- After registration, status moves from "Pending" to "Approved" in DRS once FBR confirms payment. — [DIRBS FAQs](https://dirbs.pta.gov.pk/faqs)

### Inferences
- Recommended normalized enum:
  - COMPLIANT: phrases "compliant", "PTA Approved", "Registered" without "not"
  - VALID_UNREGISTERED: "valid" plus "not Approved/Registered" or "not PTA approved"
  - NON_COMPLIANT: "non-compliant", "non compliant", or misspelling "non complaint"
  - BLOCKED_STOLEN: "blocked" plus "Stolen/Lost/Misused"
  - FRAUD_PENDING_BLOCK: "fraudulent activity", parsing the block date
  - INVALID: not GSMA-valid
  - UNKNOWN: fallback
- Always check both IMEIs of dual-SIM phones, because the status is per IMEI.
- Expect Urdu replies on some channels or periods, so the mapping should be robust or include Urdu equivalents.

### Gaps
- No primary source gave the exact current wording for a temporarily registered (120-day) IMEI, a "provisionally registered" IMEI, or a "Duplicated/Cloned" IMEI. Cloned or patched IMEIs appear to fall under the "Fraudulent activity" or "Blocked (Misused)" replies, but this is not confirmed.
- No real-world Reddit screenshot with full verbatim 2025–2026 text was found. PhoneWorld's 2018 screenshots are images not readable via fetch.
- Whether the web form, DVS app, and 8484 return identical strings in 2026 is unverified.

## 3. 8484 SMS check and *8484# USSD

### Takeaway
SMS the 15-digit IMEI to 8484, sending each IMEI separately. The reply carries one of the status types in section 2. Sending "pair" to 8484 lists IMEI–SIM pairings. PTA does not publish a per-SMS price. Ufone's page says 10 paisa per SMS (legacy wording), and the real charge is likely the operator's standard SMS rate. *8484# is a USSD menu for registration, device-count, duty, and credentials, not an IMEI status check.

### Cited Findings
- To check status, send the 15-digit IMEI as an SMS to 8484. Send "pair" to 8484 to see IMEI pairings. The FAQ states no SMS charge. — [DIRBS FAQs](https://dirbs.pta.gov.pk/faqs)
- Ufone tells users to send each IMEI to 8484 at a charge of 10 paisas, and to dial *8484# to check applicable duty/tax for "valid but not PTA approved" devices. — [Ufone Device Identification](https://www.ufone.com/device-Identification)
- General PTA-era pay-as-you-go SMS rates are around Rs 2.15–2.5 per message (Jan 2026). This is a general tariff, not specific to 8484. It conflicts with Ufone's 10-paisa figure. — [Express Tribune, Jan 2026](https://tribune.com.pk/story/2541576/all-the-taxes-and-tariffs-you-pay-on-cellular-services)
- *8484# can:
  - Register devices from a phone with a local SIM issued on the user's CNIC or passport.
  - Show the registered device count for a passport.
  - Recover DRS login credentials through the same MSISDN.
  — [DIRBS FAQs](https://dirbs.pta.gov.pk/faqs)
- The *8484# flow (Aug 2026 guide):
  1. Choose a region.
  2. Choose passport or CNIC and enter the ID number.
  3. Choose a single, dual, or triple SIM device.
  4. Enter the IMEIs and confirm.
  5. Receive an SMS with login credentials, tracking number, model, IMEI details, applicable tax, and the **PSID**.
  — [Daily Pakistan, 2 Aug 2026](https://en.dailypakistan.com.pk/02-Aug-2026/pay-pta-taxes-in-few-steps-complete-2026-guide)
- In an older (~2020) USSD flow, no OTP was needed when the MSISDN matched the CNIC holder. Otherwise an unmatched-SIM path sent login details by SMS with a document-upload link. Entering the same IMEI for both SIMs made registration fail. — [PhoneWorld USSD guide](https://www.phoneworld.com.pk/pta-introduces-ussd-registration-for-dirbs/)
- PTA addresses the 8484 service to all "telecom consumers", with no operator restriction stated. — [PTA press release page](https://pta.gov.pk/category/press-release-461909508-2023-06-01)

### Inferences
- An app can offer "Check via SMS" by opening the SMS composer pre-filled to 8484 with the IMEI. The user pays the operator rate, and the app cannot read the reply without SMS permissions. Google Play restricts READ_SMS, so having the user paste the reply in is safer.
- *8484# cannot be launched silently. An app can only open the dialer with `tel:*8484%23`.

### Gaps
- No official current tariff for 8484 was found, and there is no explicit list of supported operators (Jazz, Zong, Telenor, Ufone are presumed).
- The current reply language (English, Urdu, or both) was not confirmed for 2026.

## 4. Customs duty / tax per IMEI (FBR/WeBOC)

### Takeaway
FBR's official per-device duty lookup is WeBOC "Mobile Device Duty Information". The page has one IMEI field (maxlength 16), ASP.NET ViewState/EventValidation, and no captcha in the served HTML. PTA's DIRBS site links to it directly. FBR also publishes a "Rate of Duty and Taxes on Mobile Phones" document. The governing instruments are SRO 50(I) and 51(I) of 2019 and Customs General Order 01 of 2024.

### Cited Findings
- The WeBOC page (observed 3 Dec 2026) serves 2.8 KB of HTML with:
  - Text input `MobileDeviceDutyInformation$IMEI_Search` (maxlength 16).
  - Buttons `IMEI_Search_btn` (Search) and `Clear_Btn`.
  - Hidden `__VIEWSTATE`, `__VIEWSTATEGENERATOR`, and `__EVENTVALIDATION` fields.
  - No captcha markup and no disclaimer or terms text.
  `weboc.gov.pk/robots.txt` returns 404 (absent). — [WeBOC Mobile Device Duty Information](https://www.weboc.gov.pk/Shared/MobileDeviceDutyInformation.aspx)
- FBR's Mobile Devices page links:
  - The WeBOC Mobile Device Duty Information page.
  - The WeBOC General Duty Calculator (ItemGeneralDutyCalculator.aspx).
  - The "Rate of Duty and Taxes on Mobile Phones" download (fbr.gov.pk/Downloads/?id=25810&Type=Docs).
  - SRO 50(I)/2019 and 51(I)/2019.
  - Customs General Order 01 of 2024 (21 Mar 2024) on regularizing unregistered devices with SIM/IMEI functionality.
  — [FBR Mobile Devices page](https://www.fbr.gov.pk/mobile-devices/51149/131261)
- DIRBS links "Know Individual Mobile Duties Via FBR" to the WeBOC page. — [dirbs.pta.gov.pk](https://dirbs.pta.gov.pk/)
- FBR also published a valuation ruling PDF for mobile phone devices (Nov 2021). (search result only, not opened) — [FBR valuation PDF](https://download1.fbr.gov.pk/VALUATIONS/20211116121119450valuationMobilePhoneDevices.pdf)
- Duty is also communicated per IMEI through the *8484# flow and the PSID SMS. A secondary source says passport registration is about 20% cheaper than CNIC (unverified). — [Daily Pakistan, 2 Aug 2026](https://en.dailypakistan.com.pk/02-Aug-2026/pay-pta-taxes-in-few-steps-complete-2026-guide); [Ufone](https://www.ufone.com/device-Identification)

### Inferences
- WeBOC is the only official per-IMEI duty source without a captcha. Automated use would mean a stateful ASP.NET postback (GET, then POST with ViewState), which is fragile to markup changes. A linked or webview approach is lower-risk.

### Gaps
- No WeBOC-specific terms of use or rate-limit policy was found.
- The current FY2026-27 duty slab table was not retrieved here.

## 5. Official lists of PTA type-approved models/brands

### Takeaway
PTA now publishes a **searchable "Type Approved Equipments" database** at pta.gov.pk/approved-equipments, live since about Mar 2026 according to record timestamps. It is backed by public, unauthenticated JSON endpoints. The "Mobile Phones" category (id 3) held **7,918 records** on 3 Dec 2026. No standalone "PTA approved mobile brands" PDF for handsets was found. typeapproval.pta.gov.pk was not surfaced by search.

### Cited Findings
- pta.gov.pk/approved-equipments is a web search UI:
  - Filters: Model/Certificate Number, Equipment Category, Type Approval Holder.
  - Result columns: Model Number, Certificate, Approval Date, Manufacturer, Type Approval Holder, Category, Details.
  - No downloadable list.
  — [PTA Type Approved Equipments](https://pta.gov.pk/approved-equipments)
- Page JavaScript (observed) calls these endpoints:
  - `approved-equipments-categories`
  - `approved-equipments-organizations`
  - `/approved-equipments-search?category_id=&identifier=&organization_id=&page=`
  - `approved-equipments-show/{id}`
  — [PTA Type Approved Equipments](https://pta.gov.pk/approved-equipments)
- The categories endpoint returns JSON with 9 categories, including "Mobile Phones" (id 3), "Sim Based Other Equipment" (9), "Satellite Equipment" (5), and "Vehicle Tracking Devices" (7). They were created 16–17 Mar 2026. (observed) — [categories JSON](https://pta.gov.pk/approved-equipments-categories)
- The search for category_id=3 returns `meta.total = 7918`, 100 per page, 80 pages. (observed) — [search JSON](https://pta.gov.pk/approved-equipments-search?category_id=3&page=1)
  - Record fields: model_number, certificate_number, approval_date, expiry_date, operating_frequencies, remarks, marketing_name, brand_name, features, equipment_type, category, manufacturer, organization (TA holder), status (e.g., "APPROVED"), and country.
  - Data quality: in sampled rows, marketing_name and brand_name were null. One row lists model "SM-A600F-DS" with manufacturer "MOTOROLA" and holder "SAMSUNG GULF ELECTRONICS FZE", an apparent manufacturer mis-mapping.
- PTA's Type Approval page lists:
  - TA Procedures (23 Jul 2025), TA FAQs (23 Jul 2025), and the application form.
  - Accredited lab lists (Dec 2022) and PNAC lab accreditation guidelines (2026).
  - A 7-working-day processing timeline.
  - A "Type Approved Equipment" link to the database.
  — [PTA Type Approval page](https://pta.gov.pk/category/type-approval-3302477-2023-05-30)
- Per the TA FAQs (search snippet), "detail of approved models is available on PTA website and updated periodically". The type-approval holder must place a paper or electronic sign with the unique PTA type-approval number on each device. — [PTA TA FAQs PDF, 23 Jul 2025](https://www.pta.gov.pk/assets/media/2025-07-23-TA-FAQs.pdf)
- Older category lists exist as PDFs, e.g., satellite equipment (1 Apr 2024) and SIM-based other equipment. (search result) — [PTA satellite equipment PDF](https://www.pta.gov.pk/assets/media/satellite_equipment_01-04-2024.pdf)

### Inferences
- Type approval is per model and per TA holder, which is different from per-IMEI DIRBS compliance. A model being type-approved does not make a given grey-imported IMEI compliant. An app should present the two separately.
- The JSON endpoints are the most automatable official dataset, with no captcha and robots.txt allowing all. Low-rate caching of the Mobile Phones category is technically straightforward, but PTA's Terms of Use restrictions (section 6) still apply.

### Gaps
- No official statement on the update frequency, licensing, or permitted reuse of the approved-equipment data.
- Whether brand_name and marketing_name are populated for newer records was not checked beyond the first page.
- typeapproval.pta.gov.pk was neither verified nor found.

## 6. Terms of use and legal restrictions on automated access; precedent of enforcement

### Takeaway
robots.txt on both dirbs.pta.gov.pk and pta.gov.pk allows all crawling, and weboc.gov.pk has none. However, PTA's site-wide Terms of Use restrict content to personal, non-commercial use and prohibit copying or redistribution, citing PECA 2016. The DIRBS form's reCAPTCHA is an access control that must not be circumvented. PECA s.3 criminalizes unauthorized access with dishonest intent, but deems publicly open data authorized. No precedent of PTA acting against scraping or IMEI-check apps was found. PTA's public warnings target phishing sites impersonating DIRBS.

### Cited Findings
- dirbs.pta.gov.pk/robots.txt is `User-agent: *` with an empty `Disallow:`, so all paths are allowed. — [DIRBS robots.txt](https://dirbs.pta.gov.pk/robots.txt)
- pta.gov.pk/robots.txt has the same empty Disallow. weboc.gov.pk/robots.txt returns 404. (observed) — [PTA robots.txt](https://pta.gov.pk/robots.txt); [WeBOC robots.txt](https://weboc.gov.pk/robots.txt)
- The DIRBS footer links to PTA's Privacy Policy and Terms of Use, and DIRBS has no separate terms. — [dirbs.pta.gov.pk](https://dirbs.pta.gov.pk/)
- PTA Terms of Use (paraphrased):
  - Site content is protected under PECA 2016.
  - Copying, redistribution, use, or publication of content is prohibited.
  - Use is limited to "internal, personal, noncommercial purposes".
  - Content accuracy and timeliness are not guaranteed, and PTA disclaims liability.
  - Disputes go to binding arbitration under the Arbitration Act 1940.
  - No clause specifically addresses automated access or scraping.
  — [PTA Terms of Use](https://pta.gov.pk/category/terms-of-use-1297997424-2023-05-30)
- PECA 2016 s.3 (unauthorized access to an information system or data with dishonest intention) carries up to 3 months' imprisonment, a fine up to Rs 50,000, or both. "Unauthorized access" is defined against data not available for public use. A proviso deems access to openly public systems or data authorized. — [PECA 2016 text (Punjab CERT copy)](https://cert.punjab.gov.pk/wp-content/uploads/2023/05/peca16.pdf)
- PTA's Dec 2023 advisory warns of phishing links falsely claiming a DIRBS link, such as fake "SIM count" and "registration suspended" messages. It tells users to check only via the DIRBS site, 8484, or the PTA DVS app. — [PTA press release, 22 Dec 2023](https://pta.gov.pk/category/pta-cautions-public-on-deceptive-links-urges-public-vigilance-use-of-official-platforms-for-services-345516644-2024-07-04)
- Consumer guidance flags fake portals that mimic PTA/DIRBS to phish personal and financial data. — [PhoneWorld: Avoiding scams in PTA registration](https://www.phoneworld.com.pk/avoiding-scams-in-pta-mobile-registration-tax-payment/)
- PTA dismissed a fake social-media notice about mobile tax cuts (Jan 2026, secondary report). — [Pakistan Observer](https://pakobserver.net/?p=528439)

### Inferences
- An app that scrapes dirbs.pta.gov.pk would have to defeat reCAPTCHA. That is outside the PECA public-access proviso in spirit and is prohibited by this project's constraints. The legitimate options are user-driven webview, SMS hand-off, or DVS app hand-off.
- Commercial redistribution of PTA content, including the approved-equipment data, conflicts with PTA's ToU wording. An app should link or attribute and, ideally, seek written permission from PTA before bulk reuse.
- Given PTA's phishing advisories, an unofficial app should avoid PTA logos and any "official" claims, and should state clearly that it is not affiliated with PTA or FBR.

### Gaps
- No precedent was found of PTA or FIA action against third-party IMEI-check or tax-calculator apps or scrapers.
- WeBOC/FBR terms of use for automated access were not found.
- The effect of the 2025 PECA amendments on s.3 was not verified.

## 7. Official registration process (DIRBS DRS, PSID, payment) and complaint channels

### Takeaway
Individuals register within 60 days through the DRS portal (dirbs.pta.gov.pk/drs), USSD *8484#, or an operator franchise or service centre. There are no airport counters. A PSID is issued with the duty amount and is valid for 7 days. Payment is made at any bank via 1-Link or through JazzCash, Easypaisa, or banking apps (Government Payments → FBR → PSID). Status moves from Pending to Approved after FBR confirms payment, typically within 2–48 hours. The limit is 5 devices per calendar year. Overseas Pakistanis and foreigners can get free temporary registration for up to 120 days. Complaints go to complaint.pta.gov.pk, the PTA CMS app, or 0800-55055.

### Cited Findings
- Registration channels: DRS portal, *8484#, or MNO franchise/customer service centres. There are no airport counters, and registration must be done within 60 days. — [DIRBS Users Guide](https://dirbs.pta.gov.pk/users-guide); [DIRBS SOP page](https://dirbs.pta.gov.pk/sop)
- PSID rules:
  - The PSID carries the duty amount and is valid for 7 days, after which unpaid applications are auto-deleted.
  - Payment can be made at any commercial bank and flows to FBR via 1-Link.
  - The IMEI is whitelisted on confirmation, with status going Pending → Approved.
  - The cap is 5 devices per individual per calendar year.
  — [DIRBS FAQs](https://dirbs.pta.gov.pk/faqs)
- Payment via JazzCash, Easypaisa, or mobile banking apps: Government Payments → FBR → enter PSID. Approval generally follows within 2–48 hours with a confirmation SMS. — [Daily Pakistan, 2 Aug 2026](https://en.dailypakistan.com.pk/02-Aug-2026/pay-pta-taxes-in-few-steps-complete-2026-guide)
- Official guides:
  - [step_by_step_guide_on_drs_registration.pdf](https://dirbs.pta.gov.pk/step_by_step_guide_on_drs_registration.pdf)
  - Temporary-registration process PDF (23 Jul 2025)
  - YouTube walkthroughs
  - Temporary-registration entry at dirbs.pta.gov.pk/drs/auth/foreigners_temporary_unblocking
  — [DIRBS Users Guide](https://dirbs.pta.gov.pk/users-guide)
- The current SOP PDF is dated 13 Dec 2022 (dirbs.pta.gov.pk/DIRBS_SOP_13_dec_2022.pdf). The older 29 Jul 2019 SOP URL now returns 404. — [DIRBS SOP page](https://dirbs.pta.gov.pk/sop)
- Temporary registration:
  - Covers overseas Pakistanis, students abroad, and foreign nationals.
  - Applicants log in to DRS, choose "Temporary Registration for Overseas Pakistanis and Foreign Nationals", and enter CNIC/NICOP and passport details.
  - Arrival is verified via the FIA IBMS.
  - A Pakistani SIM in the applicant's own name and OTP verification are required.
  - It is free, for one phone per visit, for up to 120 days.
  — [ProPakistani, 29 Oct 2026](https://propakistani.pk/2026/10/29/how-overseas-pakistanis-can-register-mobile-phones-tax-free-for-120-days/)
- The 120 days run from the arrival date. Applicants who apply after 30 days get the remaining 90 days. (search snippet) — [PTA temp-reg FAQs PDF, 23 Jul 2025](https://www.pta.gov.pk/assets/media/2025-07-23-temp-reg-FAQs.pdf)
- IMEIs are suspended when the 120 days lapse. — [FBR press release](https://fbr.gov.pk/pr/fbr-to-facilitate-temporary-registration-of-o/173441)
- The facility was announced around July 2025. — [Profit, 3 Jul 2025](https://profit.pakistantoday.com.pk/2025/07/03/overseas-pakistanis-now-eligible-for-120-day-tax-free-mobile-registration)
- Complaint channels:
  - PTA CMS at https://complaint.pta.gov.pk/RegisterComplaint.aspx and https://complaint.pta.gov.pk/public/complaint/onlinecomplaints. Typical resolution is about 7 working days.
  - Helpline 0800-55055 and phone +92 51 9225329-30.
  - Email typeapproval@pta.gov.pk (general) and dirbscare@pta.gov.pk (MSISDN change).
  - Hours Mon–Thu 8:30–16:00; Fri 8:30–13:00 and 14:00–16:00.
  — [DIRBS FAQs](https://dirbs.pta.gov.pk/faqs)
- Fraud-flagged IMEIs must submit justification through the CMS portal. — [DIRBS FAQs](https://dirbs.pta.gov.pk/faqs)
- There is also a PTA CMS app (iOS id1561023794) for complaints. — [App Store: PTA CMS](https://apps.apple.com/pk/app/pta-cms/id1561023794); [PTA press release, 22 Dec 2023](https://pta.gov.pk/category/pta-cautions-public-on-deceptive-links-urges-public-vigilance-use-of-official-platforms-for-services-345516644-2024-07-04)

### Inferences
- An app's "register / pay" flow should deep-link to dirbs.pta.gov.pk/drs (or the temporary-registration URL), open the dialer with *8484#, and explain how to pay a PSID in bank or wallet apps. It should never collect the user's CNIC or passport details itself.

### Gaps
- The full text of the 13 Dec 2022 SOP and the DRS step-by-step PDF was not extracted, so the exact DRS status labels beyond Pending and Approved (e.g., Rejected) are unconfirmed.
- The PSID validity figure (7 days) comes from the FAQ. The current SOP was not checked for changes.
- Whether the Play Store version of the PTA CMS app exists, and its package id, was not checked.
