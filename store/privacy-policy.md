# Approved Hai? — Privacy Policy

**Effective date:** 3 December 2026
**App:** Approved Hai? (Android package `pk.approvedhai.approved_hai`)
**Developer:** Umair Hashmi, Pakistan. Contact: iam.umairimran@gmail.com

Approved Hai? is an independent, free app. It helps you check a phone's PTA status and estimate its mobile tax before you buy. It has **no accounts, no ads and no analytics of our own**. We run **no servers**, so we never receive your checks, your history or your IMEI numbers.

This policy explains what the app does with information, in plain words.

## 1. Short version

- Your history, notes, shop name and settings are saved **only on your phone**.
- An IMEI leaves your phone only when **you** tap Check. It goes **straight from your phone** to the official public pages of Pakistan Customs (WeBOC, weboc.gov.pk) and PTA (DIRBS, dirbs.pta.gov.pk). We do not see it.
- The app downloads public content: news headlines, the USD→PKR rate and the tax-rate table. Nothing about you is sent to get them.
- The camera and photos are used only to read an IMEI. Images are processed on your phone and never uploaded.
- The scanner uses Google ML Kit, which sends Google anonymous diagnostic data (see section 5).
- We do not sell, rent or share your data with anyone.

## 2. Information stored on your phone

| Data | Why | Where it lives |
|---|---|---|
| IMEI numbers you check, results, tax amounts, dates | Your history and offline repeat checks | The app's private database on your phone |
| Notes you add to a check | So you can remember a phone or a customer | Same database |
| Shop name (optional) | Printed on share cards | App settings on your phone |
| Settings (theme, sound, reminders, city for prayer times, news sources) | To remember your choices | App settings on your phone |
| Error log | To help you report a problem | A small log file on your phone. IMEIs in it are masked. |

You can delete any history entry from the History screen. Uninstalling the app, or clearing its storage in Android settings, deletes all of this data. We cannot delete it for you because we never have a copy.

## 3. Information that leaves your phone, and where it goes

The app talks only to the services below. Each connection uses HTTPS.

| When | Sent to | What is sent | Why |
|---|---|---|---|
| You tap **Check** (tax) | Pakistan Customs WeBOC, `www.weboc.gov.pk` | The IMEI you entered | To show the official duty information for that IMEI |
| You tap **PTA status** | PTA DIRBS, `dirbs.pta.gov.pk`, opened in an in-app browser | The IMEI is filled in for you. You solve the site's own captcha and submit it yourself. | To show the official PTA status |
| You open the News tab | Public RSS feeds of Pakistani tech-news websites, and their image servers for thumbnails | A normal web request. No personal data. | To list headlines. Tapping one opens the article on the publisher's site. |
| Calculator needs today's rate (once a day, or when you pull to refresh) | Public currency-rate file (`currency-api.pages.dev` / `cdn.jsdelivr.net`) | A normal web request. No personal data. | Today's USD→PKR rate |
| Tax-rate refresh | Public file in our GitHub repository (`raw.githubusercontent.com` / `cdn.jsdelivr.net`) | A normal web request. No personal data. | The latest published tax slabs |

Like any website, these servers see your phone's IP address and basic request details when the app connects. They handle that data under their own privacy policies. We do not control them and we receive nothing from them.

**Government websites.** WeBOC and DIRBS are run by the Government of Pakistan, not by us. When you check an IMEI, that government site receives the IMEI under its own terms and policies. Approved Hai? is **not affiliated with** PTA, FBR, Pakistan Customs or any government body.

## 4. Camera, photos and notifications

- **Camera.** Used only while the scanner is open, to read the barcode or printed IMEI on a phone box or screen. Frames are analysed on your phone and are not saved or uploaded. You can deny the camera and type the IMEI instead.
- **Photos.** If you choose "pick from gallery", Android's photo picker gives the app only the one image you select. It is read on your phone to find an IMEI and is not uploaded or kept.
- **Notifications.** Optional reminders, such as prayer times for the city you pick and app tips, are scheduled on your phone. Prayer times are calculated on your phone from the city you choose. The app does not use your location.

## 5. Google ML Kit (scanner)

The barcode and text scanner uses Google's ML Kit libraries, which run on your phone. Google states that ML Kit may send Google diagnostic and usage data. That data includes the device model, OS version, app package name and version, performance metrics, error codes and a per-installation identifier that does not identify you. Google uses it to keep ML Kit working well. The images and IMEIs you scan are **not** sent. See Google's ML Kit data disclosure: https://developers.google.com/ml-kit/android-data-disclosure

## 6. Sharing

We do not share personal data with third parties. When **you** share a result card or an error log, Android's share sheet sends it to the app and person you pick. Share cards show the IMEI masked, for example `3569 •••• •••• 809`.

## 7. Children

The app is meant for adults and teenagers buying or selling phones. It is not directed to children under 13 and does not knowingly collect information from them.

## 8. Security

Your data stays inside the app's private storage, which Android protects. All network connections use HTTPS. Because we keep no copy, nothing about you sits on our servers.

## 9. Your choices

- Use the calculator, phone prices, news and guide without entering any IMEI.
- Deny the camera, photo or notification permission at any time in Android settings.
- Turn news sources and reminders on or off in Settings.
- Delete history entries in the app, or delete everything by uninstalling or clearing app storage.

## 10. Changes

If this policy changes, we will update this page and its effective date, and mention the change in the app's release notes.

## 11. Contact

Questions or requests: **iam.umairimran@gmail.com**
Developer: Umair Hashmi
