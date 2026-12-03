# Capturing a 15-digit IMEI by scanning in Flutter (Android + iOS, Flutter 3.47 / Dart 3.12, Riverpod 3), as of December 2026

Research date: 2026-12-03. Where pub.dev showed only a relative date ("Published N days ago"), the approximate calendar date is computed from 2026-12-03 and marked "~".

Version snapshot (all checked on 2026-12-03):

| Package / SDK | Latest version found | Date | Source |
|---|---|---|---|
| mobile_scanner | 7.5.0 | 2026-11-01 (changelog) | [changelog](https://pub.dev/packages/mobile_scanner/changelog) |
| google_mlkit_text_recognition | 1.0.3 | ~2026-11-13 ("20 days ago") | [pub.dev](https://pub.dev/packages/google_mlkit_text_recognition) |
| google_mlkit_barcode_scanning | 1.0.3 | ~2026-11-13 ("20 days ago") | [pub.dev](https://pub.dev/packages/google_mlkit_barcode_scanning) |
| google_mlkit_commons | 1.0.3 | ~2026-11-13 ("20 days ago") | [pub.dev](https://pub.dev/packages/google_mlkit_commons) |
| camera_android_camerax (default Android impl. of `camera`) | 0.7.6+4 | ~2026-12-02 ("12 hours ago") | [pub.dev](https://pub.dev/packages/camera_android_camerax) |
| image_picker | 1.2.4 | ~2026-10-06 ("58 days ago") | [pub.dev](https://pub.dev/packages/image_picker) |
| text_sight (Vision on iOS + ML Kit on Android) | 1.0.1 | ~2026-11-20 ("13 days ago") | [pub.dev](https://pub.dev/packages/text_sight) |
| Native: ML Kit Text Recognition v2 (Android, bundled Latin) | com.google.mlkit:text-recognition:16.0.1 | n/a | [ML Kit docs](https://developers.google.com/ml-kit/vision/text-recognition/v2/android) |
| Native: ML Kit Text Recognition (Android, unbundled Latin) | com.google.android.gms:play-services-mlkit-text-recognition:19.0.2 | n/a | [ML Kit docs](https://developers.google.com/ml-kit/vision/text-recognition/v2/android) |
| Native: ML Kit Barcode (Android, bundled / unbundled) | barcode-scanning:17.3.0 / play-services-mlkit-barcode-scanning:18.3.1 | n/a | [ML Kit docs](https://developers.google.com/ml-kit/vision/barcode-scanning/android) |
| Native iOS ML Kit via SwiftPM | d-date/google-mlkit-swiftpm 9.0.3 | n/a | [changelog](https://pub.dev/packages/google_mlkit_text_recognition/changelog) |

---

## 1. Barcode scanning of IMEI labels: mobile_scanner vs google_mlkit_barcode_scanning, and filtering IMEI barcodes from SN/EAN

### Takeaway
Use **mobile_scanner 7.5.0** (CameraX + ML Kit on Android, AVFoundation + Apple Vision on iOS) with `formats: [BarcodeFormat.code128]`, a `scanWindow`, torch/zoom controls, and accept a barcode only if `rawValue` is exactly 15 digits **and** passes the Luhn check. Choose `google_mlkit_barcode_scanning 1.0.3` only if you build your own `camera`-based pipeline that also runs OCR on the same frames.

### Cited Findings
**mobile_scanner (current state)**
- Latest is **7.5.0 (2026-11-01)**, which added `autoTorch` ("turn the torch on in low light"). 7.4.4 (2026-11-01) fixed an Android crash when stopped/disposed right after start. 7.4.3 (2026-10-30) has Apple fixes (the AVCaptureSession starts on a user-initiated queue, and barcode errors no longer surface on the torch/zoom streams). 7.4.2 is dated 2026-09-10. 7.4.1 bumped web zxing-wasm and fixed stalled scanning when a frame was never released, plus a Gradle/AGP 9 fix. 7.4.0 added `getBestCloseRangeScanningLens()` and a `facing` filter for `getSupportedLenses` — [mobile_scanner changelog](https://pub.dev/packages/mobile_scanner/changelog)
- 7.0.0 "Migrated to the Vision API with a unified Apple codebase" and required Flutter ≥3.29.0. 7.1.0 raised the minimum to iOS 13 / macOS 10.15. 7.1.3 raised Android minSdk from 21 to 23 — [mobile_scanner changelog](https://pub.dev/packages/mobile_scanner/changelog)
- Platform engines: Android uses CameraX + ML Kit. iOS/macOS use AVFoundation + Apple Vision. Web uses ZXing. Linux/Windows are not supported — [mobile_scanner README](https://pub.dev/packages/mobile_scanner)
- Android ML Kit is **bundled by default (~3–10 MB app-size increase)**. Unbundled (downloaded through Google Play Services on first use) adds ~600 KB. Opt in with `dev.steenbakker.mobile_scanner.useUnbundled=true` in `android/gradle.properties` — [mobile_scanner README](https://pub.dev/packages/mobile_scanner)
- Feature matrix (Android / iOS): `analyzeImage` ✔/✔, `returnImage` ✔/✔, `scanWindow` ✔/✔, `autoZoom` ✔/❌ (Android only), `autoTorch` ✔ (needs light sensor)/✔, `lensType` ✔/✔. Some features need iOS 15+ (`getBestCloseRangeScanningLens`, GS1 DataBar) — [mobile_scanner README](https://pub.dev/packages/mobile_scanner)
- `MobileScannerController` defaults: `autoStart: true`, `detectionSpeed: DetectionSpeed.normal`, `detectionTimeoutMs: 250`, `facing: CameraFacing.back`, `formats: []` (all formats), `returnImage: false`, `torchEnabled: false`, `autoTorch: false`, `invertImage: false` (reads white-on-black codes at a perf cost), `autoZoom: false`, plus `cameraResolution` (Size?), `initialZoom`, and `lensType: CameraLensType.any` — [MobileScannerController API](https://pub.dev/documentation/mobile_scanner/latest/mobile_scanner/MobileScannerController-class.html)
- Controller methods: `analyzeImage(String path, {List<BarcodeFormat> formats})` → `Future<BarcodeCapture?>`, `setZoomScale(double)`, `toggleTorch()`, `start()`, `stop()`, `pause()`, `updateScanWindow(Rect?)`, `switchCamera(...)` — [MobileScannerController API](https://pub.dev/documentation/mobile_scanner/latest/mobile_scanner/MobileScannerController-class.html)
- `MobileScanner` widget params: `controller`, `onDetect`, `onDetectError`, `fit` (default `BoxFit.cover`), `errorBuilder` (receives a `MobileScannerException`), `overlayBuilder`, `placeholderBuilder`, `scanWindow` ("not supported on the web"), `scanWindowUpdateThreshold` (default 0.0), `useAppLifecycleState` (default true; auto pause/resume), `tapToFocus` (default false) — [MobileScanner widget API](https://pub.dev/documentation/mobile_scanner/latest/mobile_scanner/MobileScanner-class.html)
- README lifecycle pattern for manual control: `autoStart: false`, mix in `WidgetsBindingObserver`, `controller.start()` on `resumed` and `controller.stop()` on `inactive`, return early if there is no camera permission yet (permission dialogs trigger lifecycle changes), and dispose the controller after `super.dispose()` — [mobile_scanner README](https://pub.dev/packages/mobile_scanner)

**ML Kit barcode facts (they apply to mobile_scanner's Android engine and google_mlkit_barcode_scanning)**
- Supported formats include **Code 128**, Code 39, Code 93, Codabar, EAN-13, EAN-8, ITF, UPC-A, UPC-E, QR, PDF417, Aztec, Data Matrix — [ML Kit barcode (Android)](https://developers.google.com/ml-kit/vision/barcode-scanning/android)
- Android min API 23. Bundled `com.google.mlkit:barcode-scanning:17.3.0` adds ~2.4 MB. Unbundled `play-services-mlkit-barcode-scanning:18.3.1` adds ~200 KB — [ML Kit barcode (Android)](https://developers.google.com/ml-kit/vision/barcode-scanning/android)
- Input guidelines: the narrowest bar/module should be **≥2 px wide**. Typical apps should use 1280x720 or 1920x1080. If latency matters, use lower resolution but make the barcode fill most of the frame. No Code-128-specific pixel minimum is documented — [ML Kit barcode (Android)](https://developers.google.com/ml-kit/vision/barcode-scanning/android)
- Perf tips: **restrict formats** to the ones you need, ask for no more than ~2 MP, drop frames while the detector is busy, keep CameraX `STRATEGY_KEEP_ONLY_LATEST`, and **"wait for a consecutive series of the same value" before trusting streamed results** — [ML Kit barcode (Android)](https://developers.google.com/ml-kit/vision/barcode-scanning/android)
- Native auto-zoom (`ZoomSuggestionOptions`, bundled ≥17.2.0 / unbundled ≥18.3.0) asks for a zoom ratio when no barcode decodes. You must cap it with `setMaxSupportedZoomRatio()` — [ML Kit barcode (Android)](https://developers.google.com/ml-kit/vision/barcode-scanning/android)

**google_mlkit_barcode_scanning (alternative)**
- Latest **1.0.3 (~2026-11-13)**. iOS min **15.0** via **Swift Package Manager** (`d-date/google-mlkit-swiftpm` 9.0.3). Needs Xcode ≥15.3 and `-ObjC -all_load` in Other Linker Flags. Android minSdk 21, target/compile 36. Usage: `BarcodeScanner(formats: [...])` → `processImage(inputImage)` → `barcodeScanner.close()` — [google_mlkit_barcode_scanning](https://pub.dev/packages/google_mlkit_barcode_scanning)

**IMEI structure (for filtering)**
- IMEI = 8-digit TAC + 6-digit serial + 1 spare/check digit (15 digits). IMEISV replaces the check digit with 2 software-version digits (16 digits) — [RFC 7254](https://iana.org/go/rfc7254)
- The 15th digit is computed with the **Luhn formula (ISO/IEC 7812)** — [GSMA SG.18](https://www.gsma.com/newsroom/wp-content/uploads/SG.18-v5.11.pdf). ETSI notes the check digit is not transmitted and exists to cut manual-entry errors — [ETSI TS 100 508](https://etsi.org/deliver/etsi_TS/100500_100599/100508/06.00.00_60/ts_100508v060000p.pdf)
- Before 2003 the format was 6-digit TAC + 2-digit FAC, and the check digit was often transmitted as 0 — [Teltonika wiki](https://wiki.teltonika-gps.com/view/Special:MobileDiff/11247) (secondary source)
- GSMA TS.06 (IMEI allocation/approval) is at v27.0 — [GSMA TS.06 v27.0](https://imeidb.gsma.com/imei/resources/documents/TS.06%20v27.0.pdf)

### Inferences
- **Recommended barcode config for box labels:** `MobileScannerController(formats: const [BarcodeFormat.code128], detectionSpeed: DetectionSpeed.normal, cameraResolution: const Size(1920, 1080), autoZoom: true /* Android only */, autoTorch: true)`. Use a wide, short `scanWindow` (about 85–90% of width × 20–25% of height) because IMEI barcodes are long and thin. Restricting to Code-128 speeds up detection and drops EAN-13/UPC/QR noise at the decoder level (per the ML Kit "restrict formats" tip).
- **IMEI barcode acceptance filter** (each condition is cheap and independent):
  1. `barcode.format == BarcodeFormat.code128` (some labels could use other 1D symbologies; if you widen `formats`, keep the digit/Luhn filter).
  2. `RegExp(r'^\d{15}$').hasMatch(raw)` after `trim()`. This rejects 13-digit EAN-13, 12-digit UPC-A, 16-digit IMEISV, and alphanumeric S/N barcodes.
  3. `luhnValid(raw)`. Sample verified locally: `356938035643809` sums to 70 and passes.
  4. Optionally, a TAC sanity check: on dual-SIM boxes, the two IMEIs usually share an 8-digit TAC. This is a heuristic only (see Gaps).
  - Luhn for IMEI: going left to right over 15 digits, double the digits at the 2nd, 4th, …, 14th positions (subtract 9 if the result is >9), sum all 15, and the IMEI is valid if `sum % 10 == 0`. Code-128 already has its own mod-103 check character, so a decoded barcode that passes Luhn is very reliable after a single frame. One or two agreeing frames is enough for barcodes, while OCR needs more voting (see section 2).
- **Dual-IMEI boxes:** keep a `Set<String>` of accepted IMEIs across frames and close the scanner once two distinct valid IMEIs are captured, or offer "Done" after one for single-SIM phones. `DetectionSpeed.noDuplicates` would suppress repeats (useful for collecting both), but the enum values were not confirmed this session.
- **Do not** add both mobile_scanner and google_mlkit_barcode_scanning to the app. On Android both bundle ML Kit barcode models, so you would pay twice in app size.
- Because mobile_scanner ≥7.0.0 uses Apple Vision on iOS (not GoogleMLKit), it should no longer conflict with the google_mlkit_* iOS packages. The old CocoaPods MLKit version clashes came from mobile_scanner ≤6 using ML Kit on iOS.

### Gaps
- No benchmark (accuracy or latency) comparing Apple Vision vs ML Kit Code-128 decoding was found.
- The `scanWindow` coordinate space was not documented on the fetched API page (whether it is widget-local logical pixels and how `BoxFit` maps it). Check the repo's `example/lib/barcode_scanner_window.dart` before implementing.
- `DetectionSpeed` enum values and semantics were not confirmed this session.
- No authoritative source was found confirming that phone box IMEI barcodes are always Code-128, or whether some vendors encode a prefix (e.g. "IMEI") inside the barcode payload. Test on real boxes. If a prefix appears, extract `\d{15}` from the payload instead of requiring `^\d{15}$`.

---

## 2. OCR of printed/on-screen IMEI digits: google_mlkit_text_recognition, Apple Vision alternatives, wrappers, and accuracy tricks

### Takeaway
**google_mlkit_text_recognition 1.0.3** (on-device ML Kit v2, Latin script, iOS 15+ via SwiftPM) is the mainstream cross-platform choice. Apple Vision (`VNRecognizeTextRequest`, iOS 13+, or `RecognizeTextRequest` on iOS 18+) is the native iOS alternative, wrapped by small packages such as `text_sight 1.0.1`. Accuracy comes mostly from post-processing: restrict to a guide box, normalize separators and OCR confusions, require 15 digits plus Luhn, and require agreement across several frames.

### Cited Findings
**google_mlkit_text_recognition**
- Latest **1.0.3** (~2026-11-13). It bumps `google-mlkit-swiftpm` to 9.0.3 "to resolve conflicts with firebase-ios-sdk 13" — [changelog](https://pub.dev/packages/google_mlkit_text_recognition/changelog)
- **1.0.0 migrated iOS from CocoaPods to Swift Package Manager** (`d-date/google-mlkit-swiftpm` 9.0.2), with only the base Latin library linked by default. 1.0.1: "Apps using SPM must set their iOS deployment target to at least 15.0." 1.0.2 added a FlutterFramework dependency for Flutter SPM compatibility and AGP 9.1.0 — [changelog](https://pub.dev/packages/google_mlkit_text_recognition/changelog)
- 0.17.0 raised the minimum to **Flutter ≥3.44.0 and Dart ^3.12.0**, which is compatible with Flutter 3.47 / Dart 3.12. 0.16.0 migrated to Kotlin/Swift, compileSdk 36, and added Apple Silicon simulator support on iOS 26+. 0.15.1 moved native libraries to Android `text-recognition` 16.0.1 and iOS `GoogleMLKit/TextRecognition` 9.0.0 — [changelog](https://pub.dev/packages/google_mlkit_text_recognition/changelog)
- Requirements: iOS min **15.0**, Xcode ≥15.3, Swift 5.9 via SwiftPM. **No 32-bit (armv7/i386)**. iOS setup needs `-ObjC` and `-all_load` in Other Linker Flags and **`LatinOCRResources.bundle` added to Copy Bundle Resources**. Android minSdk 21, target/compile 36 — [pub.dev](https://pub.dev/packages/google_mlkit_text_recognition)
- Scripts: Chinese, Devanagari, Japanese, Korean, Latin. **On iOS only Latin is currently supported** (other scripts fall back to Latin). On Android Latin is bundled by default — [pub.dev](https://pub.dev/packages/google_mlkit_text_recognition)
- API: `TextRecognizer(script: TextRecognitionScript.latin)` → `processImage(inputImage)` → `RecognizedText` (blocks → lines → elements → symbols) → `close()`. Line confidence and angle are **Android-only** — [pub.dev](https://pub.dev/packages/google_mlkit_text_recognition)
- ML Kit v2 Android size: **bundled ≈ 4 MB per script per architecture**. Unbundled (Play Services) ≈ 260 KB. Bundled Latin = `com.google.mlkit:text-recognition:16.0.1`, unbundled Latin = `play-services-mlkit-text-recognition:19.0.2` — [ML Kit text v2 (Android)](https://developers.google.com/ml-kit/vision/text-recognition/v2/android)
- Input guidelines: characters should be **≥16×16 px**, with no gain above about 24×24 px. A full-width business card works at 640×480, and a letter page may need 720×1280. Poor focus hurts accuracy, so ask the user to recapture. Use the lowest resolution that keeps characters at that size — [ML Kit text v2 (Android)](https://developers.google.com/ml-kit/vision/text-recognition/v2/android)
- Real-time tips: throttle and **drop frames while the detector is running**, keep CameraX `STRATEGY_KEEP_ONLY_LATEST`, and capture YUV_420_888 (camera2) or NV21 (legacy Camera) — [ML Kit text v2 (Android)](https://developers.google.com/ml-kit/vision/text-recognition/v2/android)

**Apple Vision alternatives**
- `VNRecognizeTextRequest` is available from **iOS 13.0**. Key knobs: `recognitionLevel` (accuracy vs speed), `usesLanguageCorrection`, `customWords`, `minimumTextHeight` (relative to image height), `recognitionLanguages`, `automaticallyDetectsLanguage`, revisions 1–3. It inherits from `VNImageBasedRequest` — [Apple: VNRecognizeTextRequest](https://developer.apple.com/documentation/vision/vnrecognizetextrequest)
- VisionKit **`DataScannerViewController` (iOS 16+)** scans live video for text and machine-readable codes in one native UI. It has `recognizedDataTypes`, `qualityLevel`, `recognizesMultipleItems`, `regionOfInterest`, pinch-to-zoom, highlighting, and `capturePhoto()`. Check `isSupported` and `isAvailable` before use, and add `NSCameraUsageDescription` — [Apple: DataScannerViewController](https://developer.apple.com/documentation/visionkit/datascannerviewcontroller)
- **text_sight 1.0.1** (~2026-11-20) uses Apple Vision on iOS (`RecognizeTextRequest` on 18+, `VNRecognizeTextRequest` on 15–17) and **ML Kit Text Recognition v2 (Latin)** on Android. It requires iOS 15.0 / Android API 24 and offers live `TextSightView` + `TextSightController`, still-image `recognizeImage(bytes)` / `recognizePath(...)`, and an `roi` rectangle in `TextSightOptions`. Caveats: **unverified uploader**, 10 likes, ~1.89k downloads — [text_sight](https://pub.dev/packages/text_sight)
- Other wrappers found: `vision_text_recognition` 1.0.2 (Apple Vision on iOS, ML Kit on Android, iOS min 13.0) — [vision_text_recognition](https://pub.dev/packages/vision_text_recognition). `apple_vision_recognize_text` (iOS/macOS only, docs inconsistent) — [apple_vision_recognize_text](https://pub.dev/packages/apple_vision_recognize_text). `unified_apple_vision` — [unified_apple_vision](https://pub.dev/documentation/unified_apple_vision/latest/)

**IMEI format facts used by the parser**
- IMEI is 15 digits (TAC 8 + SNR 6 + check digit 1). IMEISV is 16 digits — [RFC 7254](https://iana.org/go/rfc7254). The check digit uses Luhn — [GSMA SG.18](https://www.gsma.com/newsroom/wp-content/uploads/SG.18-v5.11.pdf)

### Inferences
- **Recommendation:** use google_mlkit_text_recognition for both platforms. You get one code path and one parser, Latin is the only script needed for digits, and it shares the `InputImage` plumbing with google_mlkit_barcode_scanning. Consider Apple Vision (through text_sight or a small custom platform channel) only if iOS field tests show ML Kit misreading digits on glossy phone screens. With Vision, set `usesLanguageCorrection = false` (digits aren't words) and use `.accurate` for still images.
- **Guide-box cropping:** the Flutter ML Kit API takes a whole `InputImage` and has no ROI parameter. The cheap approach is to keep only `TextLine`/`TextElement` results whose `boundingBox` center falls inside the guide box mapped to image coordinates (rotation and lens direction matter; see section 4). For still images (gallery or captured photo), physically crop with the `image` package before OCR to drop distracting text.
- **Normalization pipeline per `TextLine`** (and per line pair, since a label and its number may split across lines):
  1. Uppercase the line, then find a label with `RegExp(r'IMEI\s*(?:\(?\s*(?:SLOT|SIM)?\s*([12])\s*\)?)?\s*[:#]?', caseSensitive: false)` to tag IMEI1/IMEI2. Also detect lines starting with `MEID`, `EID`, `S/N`, `SERIAL`, `ICCID`, `IMEISV`/`SV` so you can ignore their numbers.
  2. Inside candidate tokens (runs of mostly digits, e.g. ≥12 of 15 characters already digits), map common confusions: `O,o,Q,D→0`, `I,l,|,i,!,L→1`, `Z,z→2`, `S,s→5`, `B→8`, `G,b→6`, `T→7`, `g,q→9`. Apply this **only** inside digit-dominant tokens so label words aren't mangled.
  3. Collapse separators between digits: allow spaces, `-`, `/`, `.` (e.g. "35 693803 564380 9", "35-693803-564380-9", "IMEI1: 356938035643809/01" where "/01" is an SV suffix).
  4. Extract with a tolerant regex such as `(?<!\d)\d(?:[ \-/.]?\d){14}(?!\d)`, then strip non-digits. Reject 16+ digit runs (IMEISV, EID, ICCID). Dart `RegExp` follows ECMAScript and supports lookbehind. If in doubt, use `(?:^|\D)(\d(?:[ \-/.]?\d){14})(?=\D|$)`.
  5. Keep only candidates that pass **Luhn**. Luhn catches every single-digit substitution and almost all adjacent transpositions, which covers the typical OCR error class. Note the remaining chance: a random 15-digit string passes Luhn about 1 time in 10, so voting is still needed.
- **Multi-frame consensus:** keep a `Map<String,int>` of Luhn-valid candidates seen in the last N processed frames (e.g. a 2–3 s window). Accept when one value reaches ≥3 hits (barcode: ≥1–2) and has at least 2× the count of any competitor. Show the candidate with a progress indicator while it accumulates. This mirrors ML Kit's own advice to "wait for a consecutive series of the same value". A digit-wise majority vote across frames (same-length candidates aligned by position) can repair a single flickering digit before the Luhn check.
- **Dual SIM:** associate a number with "IMEI1"/"IMEI 2"/"IMEI (slot 2)" by vertical proximity (same line or the next line below the label, using `boundingBox.top`). If labels are missing, treat the first two distinct valid IMEIs (top to bottom) as IMEI1 and IMEI2 and let the user confirm or swap.
- **Live stream vs still capture:** live stream (throttled) gives instant feedback and works well on printed box digits. For photographing **another phone's screen** (*#06#, Settings > About), moiré, glare and refresh banding make single frames noisy. Voting across frames helps, and a "Capture" button that runs OCR on a full-resolution still (through the `camera` plugin's `takePicture()`, or image_picker's camera source) is a good fallback.
- **App size budget (Android, bundled):** ML Kit text Latin (~4 MB per ABI) + mobile_scanner bundled barcode (~3–10 MB). With AAB/ABI splits each user downloads one ABI. The unbundled variants cut this to ~260 KB + ~600 KB but need Google Play Services and a first-use download, so bundled is safer for offline or first-run use.

### Gaps
- No size figure was found for the iOS ML Kit Text Recognition (SwiftPM) binary. Measure it with an Xcode archive/App Thinning report.
- No published head-to-head accuracy comparison of ML Kit vs Apple Vision on digit strings was found.
- No source confirmed whether google_mlkit 1.0.x can still be consumed through CocoaPods. The changelog only describes SPM, so plan to enable Flutter's Swift Package Manager integration for iOS and verify it with `flutter build ios`. Also verify that the `-all_load` linker flag does not cause duplicate-symbol errors with other plugins (e.g. Firebase).
- No reliable Flutter wrapper for VisionKit `DataScannerViewController` was found. Using it would need a custom platform view or method channel.

---

## 3. Can the app read the device's own IMEI (Android 10+ / iOS)? And the *#06# dialer deep-link alternative

### Takeaway
**No.** On Android 10+ IMEI access needs the privileged `READ_PRIVILEGED_PHONE_STATE`, which Play Store apps cannot hold (`SecurityException` when targeting API 29+). On iOS, apps cannot read IMEI at all. A `tel:*%2306%23` link **does not work on iOS** (Apple's Phone app refuses `*`/`#`). On Android it usually only **pre-fills** the dialer, and behaviour varies by OEM dialer. The best UX is therefore guided instructions plus scanning, with a dialer shortcut on Android only.

### Cited Findings
- "Starting in Android 10, apps must have the `READ_PRIVILEGED_PHONE_STATE` privileged permission in order to access the device's non-resettable identifiers, which include both IMEI and serial number." "Third-party apps installed from the Google Play Store cannot declare privileged permissions." Affected methods: `Build.getSerial()`, `TelephonyManager.getImei()`, `getDeviceId()`, `getMeid()`, `getSimSerialNumber()`, `getSubscriberId()` — [Android 10 privacy changes](https://developer.android.com/about/versions/10/privacy/changes)
- Apps targeting Android 10+ get a **`SecurityException`**. Apps targeting ≤9 get `null`/placeholder data with `READ_PHONE_STATE`, or a `SecurityException` without it. Exceptions: device/profile-owner apps (need only `READ_PHONE_STATE`) and apps with carrier privileges — [Android 10 privacy changes](https://developer.android.com/about/versions/10/privacy/changes)
- iOS: Apple forum answers say iOS/iPadOS apps are not permitted to access IMEI/IMSI programmatically, not even in corporate deployments. An MDM server can query it and the app can correlate server-side — [Apple Developer Forums thread 729866](https://developer.apple.com/forums/thread/729866); [Apple Support Community thread](https://discussions.apple.com/thread/255047207) (via search summary). `identifierForVendor` is the sanctioned per-vendor ID and is not an IMEI — [Apple: identifierForVendor](https://developer.apple.com/documentation/uikit/uidevice/identifierforvendor)
- iOS `tel:` links: "if a URL contains the `*` or `#` characters, the Phone app does not attempt to dial the corresponding phone number." The purpose is to stop malicious redirection of calls or changes to phone/account behaviour — [Apple Phone Links reference](https://developer.apple.com/library/archive/featuredarticles/iPhoneURLScheme_Reference/PhoneLinks/PhoneLinks.html)
- Android `ACTION_DIAL` with `*#06#`: developer reports say the intent opens the dialer with the code **pre-filled but not executed**. The `#` must be encoded as `%23` (`tel:*%2306%23`) or the URI is cut at the fragment. One report saw "Connection problem or invalid MMI code" when pressing Call — [B4X forum](https://www.b4x.com/android/forum/threads/compose-not-call-a-number.11346/latest); [Automate group](https://groups.google.com/g/automate-user/c/cQzu-Dy7HGE); [SO archive](https://kiwix.lema.org/stackoverflow.com_en_all_2023-11/questions/25213976/fail-to-display-imei-using-code-snippet). These are community sources; no official Android doc covers MMI codes via intents.
- Historical note: a 2012 SANS diary described `tel:` links that executed codes directly on some Android phones (a USSD attack vector), while iPhones prompted first. That behaviour was treated as a vulnerability — [SANS ISC diary 14173](https://isc.sans.edu/diary/14173)

### Inferences
- **UX recommendation:**
  - **Android:** a "Show my IMEI" button that calls `launchUrl(Uri.parse('tel:*%2306%23'))` (url_launcher, `LaunchMode.externalApplication`). Many stock dialers (Google Phone, Samsung) react to `*#06#` as it is typed, but when it is injected by intent the user may need to delete the last `#` and retype it. Add a one-line hint. The IMEI then shows on the same phone, so the user cannot scan it with that phone's camera. Offer (a) screenshot → gallery import (section 6), or (b) "Copy" (some dialogs allow long-press) then paste into a text field with the same parser and Luhn validation.
  - **iOS:** no deep link. Show instructions: open Phone → Keypad → type `*#06#`, or Settings → General → About → scroll to IMEI (long-press to copy). Then offer paste or screenshot import. Clipboard paste is the lowest-friction path on iOS. Run the same `\d{15}` + Luhn parser on the clipboard text.
  - Always keep manual entry with live Luhn validation as a fallback.
- Do not request `READ_PHONE_STATE` to read IMEI. It will not work on API 29+ and adds a scary permission prompt and Play policy scrutiny.

### Gaps
- No official Android documentation was found on whether AOSP/Google Phone auto-executes `*#06#` when it arrives via `ACTION_DIAL`. Behaviour must be tested on target OEM dialers.
- On Android 11+ (package visibility), `canLaunchUrl` for `tel:` may need a `<queries>` entry for `android.intent.action.DIAL` in the manifest. This is url_launcher README guidance that was not fetched this session.
- The exact iOS Settings path and the iPhone *#06# screen content (EID/IMEI/IMEI2/MEID) were not verified from an Apple page this session.

---

## 4. Camera package choice for a combined barcode + OCR scanner, and running ML Kit on camera frames efficiently

### Takeaway
mobile_scanner's preview exposes barcodes only, not raw frames for OCR. So either (A) use **two modes**: mobile_scanner for barcodes plus a `camera`-plugin screen streaming frames to google_mlkit_text_recognition for OCR, or (B) build **one pipeline** on the `camera` plugin that feeds the same `InputImage` to google_mlkit_barcode_scanning and google_mlkit_text_recognition. B gives one camera session and one ML engine on both platforms, but you own the frame conversion, rotation and throttling code.

### Cited Findings
- `InputImage` from `CameraImage`: configure `CameraController(imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888)`. Do not use `ResolutionPreset.max` (it fails on some phones). The reference conversion **rejects anything except nv21 (Android) / bgra8888 (iOS)** and requires **exactly one plane**. Three-plane yuv_420_888/yv12 must be converted to NV21 first (see the example app's `camera_view.dart`) — [google_mlkit_commons](https://pub.dev/packages/google_mlkit_commons)
- Rotation: on iOS, `InputImageRotationValue.fromRawValue(sensorOrientation)`. On Android, map `DeviceOrientation` → {portraitUp:0, landscapeLeft:90, portraitDown:180, landscapeRight:270}. For the back camera use `(sensorOrientation - deviceRotation + 360) % 360`, for the front camera `(sensorOrientation + deviceRotation) % 360`, then call `InputImageRotationValue.fromRawValue(...)`. Metadata = `size`, `rotation` (used on Android only), `format`, `bytesPerRow` (from the plane, used on iOS). Rotation plus `lensDirection` are also needed to map bounding boxes onto the preview — [google_mlkit_commons](https://pub.dev/packages/google_mlkit_commons)
- **Conflicting sources on Android NV21 with CameraX:** google_mlkit_commons says the default CameraX implementation in `camera` "does not support nv21 image streaming" and suggests configuring `camera_android` (Camera2) instead — [google_mlkit_commons](https://pub.dev/packages/google_mlkit_commons). The newer camera_android_camerax 0.7.6+4 page says that with `ImageFormatGroup.nv21` "streamed images still report the yuv420 format, but their data is NV21-formatted" — [camera_android_camerax](https://pub.dev/packages/camera_android_camerax)
- camera_android_camerax is the **endorsed default** Android implementation since `camera: ^0.11.0`. You can opt back into `camera_android`. `ResolutionPreset.low` (240p) is unsupported and falls back to 480p. Background streaming on Android 14+ needs `FOREGROUND_SERVICE_CAMERA` — [camera_android_camerax](https://pub.dev/packages/camera_android_camerax)
- ML Kit perf rules: drop frames while busy, throttle, use the lowest resolution that keeps characters ≥16 px (text) and modules ≥2 px (barcodes), and stay at or under ~2 MP — [ML Kit text v2](https://developers.google.com/ml-kit/vision/text-recognition/v2/android); [ML Kit barcode](https://developers.google.com/ml-kit/vision/barcode-scanning/android)
- mobile_scanner's controller exposes barcode results (`BarcodeCapture`, optionally with `image` bytes when `returnImage: true`), plus `analyzeImage(path)` for files. Its API lists no raw-frame stream for third-party processing — [MobileScannerController API](https://pub.dev/documentation/mobile_scanner/latest/mobile_scanner/MobileScannerController-class.html)
- mobile_scanner 7.4.1 fixed "stalled scanning when a frame was never released", a reminder that frame release and back-pressure bugs are a real risk in custom pipelines — [mobile_scanner changelog](https://pub.dev/packages/mobile_scanner/changelog)

### Inferences
- **Recommended architecture (pragmatic):**
  - **Mode "Barcode" (default for box labels):** mobile_scanner 7.5.0. It handles the camera, lifecycle, torch, zoom, `scanWindow`, and the Android auto-zoom/auto-torch features with almost no code.
  - **Mode "Text" (for *#06# / About screens / box digits without a barcode):** `camera` (`ResolutionPreset.high` ≈ 720p, which keeps 15-digit strings above 16 px per char when the text fills the guide box) + `startImageStream` → google_mlkit_text_recognition.
  - Switch modes with a segmented control. Fully `stop()`/`dispose()` one camera owner before starting the other, because two plugins cannot hold the camera at once.
- **Single-pipeline alternative (B):** `camera` + google_mlkit_barcode_scanning (Code-128 only) on every processed frame, and text recognition on every 2nd–3rd processed frame or only after ~1 s with no barcode hit. This gives one preview and automatic fallback from barcode to OCR without a mode switch, at the cost of more code. Run both detectors on the same `InputImage` sequentially (not in parallel) to avoid doubling memory and CPU.
- **Frame loop skeleton:** `bool _busy=false; DateTime _last=...; onFrame(img){ if(_busy || now-_last < 300ms) return; _busy=true; try { final input=_toInputImage(img); if(input==null) return; final text=await recognizer.processImage(input); _vote(parse(text)); } finally { _busy=false; _last=now; } }`. Throttling at 250–400 ms (≈3 OCR passes/s) is enough for voting and keeps the battery cost moderate.
- **If using CameraX (default) on Android:** build `InputImageMetadata(format: InputImageFormat.nv21, ...)` explicitly instead of `InputImageFormatValue.fromRawValue(image.format.raw)`, because CameraX reports `yuv420` even when the bytes are NV21. If that fails on a device, pin `camera_android` (Camera2) as the commons README suggests. Test both on low-end devices.
- **Battery/perf:** stop the image stream as soon as the result is accepted. Pause on `AppLifecycleState.inactive` and resume on `resumed`. Avoid `ResolutionPreset.max`. Close recognizers/scanners in `dispose`. Keep the torch off unless the user enables it (or `autoTorch` in mobile_scanner). Don't hold every frame in Riverpod state: push only parsed candidates and the vote result to a `Notifier`.
- **Riverpod 3 shape (suggestion):** an `autoDispose` `NotifierProvider<ImeiScanNotifier, ImeiScanState>` holding `{mode, candidates: Map<String,int>, imei1, imei2, status}`. Camera and scanner controllers stay in the widget `State` (they are tied to widget lifecycle and platform views). The notifier exposes `onBarcode(raw)`, `onOcr(RecognizedText)`, `onClipboard(text)`, `reset()`.

### Gaps
- The CameraX NV21 plane count (one plane vs three) under `camera_android_camerax` 0.7.6+4 was not confirmed. The two sources above conflict, so test it.
- Whether mobile_scanner's `onDetect` fires (with `returnImage`) on frames with **no** barcode, which would make OCR-on-returned-image possible, was not confirmed. Since `BarcodeCapture.image` is encoded image bytes, using it for OCR would also need a temp file plus `InputImage.fromFilePath`, which is too slow for live use.
- The latest version number of the umbrella `camera` package was not fetched (only `camera_android_camerax` 0.7.6+4).

---

## 5. Permissions setup and graceful handling of denied camera permission

### Takeaway
Declare `NSCameraUsageDescription` (and `NSPhotoLibraryUsageDescription` if you use the gallery) in iOS `Info.plist`. On Android, the camera plugins request the runtime CAMERA permission. Handle denial in mobile_scanner's `errorBuilder` (it receives a `MobileScannerException`) or in your own pre-check, with a clear "Open Settings" path and always-available manual entry, paste, and gallery import.

### Cited Findings
- mobile_scanner iOS: add `NSCameraUsageDescription`. If the gallery is used via image_picker, also add `NSPhotoLibraryUsageDescription`. The README gives no specific Android permission steps — [mobile_scanner README](https://pub.dev/packages/mobile_scanner)
- The mobile_scanner `errorBuilder` builds the error UI and receives a `MobileScannerException` — [MobileScanner widget API](https://pub.dev/documentation/mobile_scanner/latest/mobile_scanner/MobileScanner-class.html)
- The README lifecycle example returns early when the controller has no camera permission yet, because permission dialogs fire lifecycle changes (`inactive`/`resumed`) — [mobile_scanner README](https://pub.dev/packages/mobile_scanner)
- VisionKit's DataScanner also requires `NSCameraUsageDescription` and user consent. `isAvailable` reports whether camera access is granted and unrestricted — [Apple: DataScannerViewController](https://developer.apple.com/documentation/visionkit/datascannerviewcontroller)
- image_picker iOS keys: `NSPhotoLibraryUsageDescription` (App Store policy requires it even if `requestFullMetadata: false` means it is never requested), `NSCameraUsageDescription`, and `NSMicrophoneUsageDescription` only for video — [image_picker](https://pub.dev/packages/image_picker)
- Android 10+ restricts some camera metadata (`getCameraCharacteristics`) unless the app holds `CAMERA` — [Android 10 privacy changes](https://developer.android.com/about/versions/10/privacy/changes)

### Inferences
- **Info.plist:**
  ```xml
  <key>NSCameraUsageDescription</key>
  <string>The camera is used to scan the IMEI barcode or digits from your phone box or screen.</string>
  <key>NSPhotoLibraryUsageDescription</key>
  <string>Pick a screenshot that shows your IMEI so it can be read automatically.</string>
  ```
- **AndroidManifest.xml:** declare `<uses-permission android:name="android.permission.CAMERA"/>` explicitly, even if a plugin merges it in, plus `<uses-feature android:name="android.hardware.camera" android:required="false"/>` so devices without a camera can still install the app (manual entry still works). Do **not** add `READ_PHONE_STATE` (see section 3).
- **Denied handling:** on `MobileScannerException` with a permission-denied error code (or a `CameraException` code like `CameraAccessDenied` from the `camera` plugin), replace the preview with an explanation card offering "Open Settings" (e.g. `permission_handler`'s `openAppSettings()` or the `app-settings:` URL on iOS), "Pick screenshot", "Paste IMEI", and "Type manually". Re-check the permission on `AppLifecycleState.resumed` so returning from Settings restores the camera automatically. Request the permission only when the user taps "Scan", not at app start.
- **Min platform versions to set:** iOS deployment target **15.0** (required by google_mlkit 1.0.x SPM, also enough for mobile_scanner ≥7.1 iOS 13 and its iOS-15 features). Android `minSdk` **≥24** if you adopt text_sight, otherwise ≥23 (mobile_scanner ≥7.1.3 and ML Kit barcode require 23).

### Gaps
- The exact `MobileScannerErrorCode` enum value for denied permission (likely `permissionDenied`) was not confirmed this session. Check `MobileScannerErrorCode` docs.
- The latest `permission_handler` version and its Podfile macro requirements (e.g. `PERMISSION_CAMERA=1`) were not researched. Note that google_mlkit is now SPM-based, so Podfile-based configuration may not apply to every plugin.
- Whether the `camera` / mobile_scanner Android plugin manifests auto-merge the `CAMERA` permission was not confirmed.

---

## 6. Gallery screenshot import: image_picker + ML Kit on a file

### Takeaway
Use **image_picker 1.2.4** (`pickImage(source: ImageSource.gallery)`, Android Photo Picker on 13+, PHPicker on iOS 14+), then on the returned path run **both** `mobile_scanner`'s `analyzeImage(path, formats: [BarcodeFormat.code128])` and ML Kit OCR via `InputImage.fromFilePath(path)`. Feed the results through the same 15-digit + Luhn parser. Screenshots of *#06# or Settings > About are clean, high-contrast digital text, so OCR is far more reliable than camera capture.

### Cited Findings
- image_picker latest **1.2.4** (~2026-10-06). On **Android 13+** it uses the Android Photo Picker (optional on ≤12). iOS uses **PHPicker on iOS 14+**. Required plist keys are listed in section 5 — [image_picker](https://pub.dev/packages/image_picker)
- `InputImage.fromFilePath(filePath)` / `InputImage.fromFile(file)` create ML Kit inputs from files. Rotation metadata is not needed for files — [google_mlkit_commons](https://pub.dev/packages/google_mlkit_commons)
- mobile_scanner `analyzeImage(String path, {List<BarcodeFormat> formats})` decodes barcodes from an image file on Android and iOS (not web) — [MobileScannerController API](https://pub.dev/documentation/mobile_scanner/latest/mobile_scanner/MobileScannerController-class.html); [mobile_scanner README](https://pub.dev/packages/mobile_scanner)
- Alternatively, text_sight offers `TextSight.recognizePath(...)` / `recognizeImage(bytes)` without a camera — [text_sight](https://pub.dev/packages/text_sight)

### Inferences
- **Flow:** `final x = await ImagePicker().pickImage(source: ImageSource.gallery); if (x == null) return;` then run in sequence `final bc = await scannerController.analyzeImage(x.path, formats: const [BarcodeFormat.code128]);` and `final txt = await TextRecognizer(script: TextRecognitionScript.latin).processImage(InputImage.fromFilePath(x.path));`. Merge Luhn-valid 15-digit candidates, using label proximity to tag IMEI1/IMEI2. Skip multi-frame voting (one image), so **always show a confirm screen** with the parsed IMEI(s) highlighted and editable.
- A photo of a phone box or a *#06# screen also works through this path (the user takes the photo with the system camera, then imports it). This is a useful fallback when live scanning struggles.
- Very large photos (12–48 MP) slow OCR without improving accuracy. ML Kit gains nothing above about 24 px per character, so downscale large camera photos (image_picker `maxWidth` or the `image` package) to about 2000 px on the long edge before OCR. Screenshots are usually small enough as-is.
- Screenshots may contain many other numbers (time, battery %, EID 32 digits, MEID, serial). The 15-digit + Luhn + "not part of a longer digit run" rules plus label proximity handle this. Prefer numbers whose nearest label contains "IMEI".

### Gaps
- image_picker's `maxWidth`/`imageQuality` parameters and whether Android 13+ Photo Picker needs no `READ_MEDIA_IMAGES` permission were not confirmed on the fetched page.
- No source was found on whether mobile_scanner's `analyzeImage` on iOS (Apple Vision) handles very large HEIC gallery images efficiently. Test with HEIC photos.

---

## 7. Recommended end-to-end approach per IMEI source (a)–(d)

### Takeaway
(a) Box label: barcode first (mobile_scanner, Code-128, 15 digits + Luhn), with OCR fallback. (b) *#06# on another phone: live OCR with ROI, voting and a capture fallback. Some phones also show barcodes there, so try barcode in parallel. (c) Screenshot: image_picker plus file-based barcode and OCR. (d) Settings > About: same as (b) when scanning another phone's screen, or clipboard paste / screenshot when it is the user's own phone. The device's own IMEI can never be read programmatically.

### Cited Findings
- Code-128 is supported by ML Kit (Android engine of mobile_scanner) — [ML Kit barcode](https://developers.google.com/ml-kit/vision/barcode-scanning/android). mobile_scanner uses Apple Vision on iOS — [mobile_scanner README](https://pub.dev/packages/mobile_scanner)
- OCR character-size and focus guidance (≥16 px per char, recapture if blurry) — [ML Kit text v2](https://developers.google.com/ml-kit/vision/text-recognition/v2/android)
- Streaming results should be confirmed over consecutive frames — [ML Kit barcode](https://developers.google.com/ml-kit/vision/barcode-scanning/android)
- Apps cannot read their own device IMEI on Android 10+ — [Android 10 privacy changes](https://developer.android.com/about/versions/10/privacy/changes). Or on iOS — [Apple Developer Forums 729866](https://developer.apple.com/forums/thread/729866)
- iOS will not dial `tel:` URLs containing `*`/`#` — [Apple Phone Links](https://developer.apple.com/library/archive/featuredarticles/iPhoneURLScheme_Reference/PhoneLinks/PhoneLinks.html)

### Inferences
- **(a) Phone box label:** default to Barcode mode with a horizontal guide box ("Line up the IMEI barcode inside the box"), torch toggle, and pinch/slider zoom (`setZoomScale`). Accept immediately on the first Luhn-valid 15-digit Code-128. If the box has two IMEI barcodes, keep scanning until two distinct values appear or the user taps "Only one IMEI". After ~5 s with no valid barcode, suggest "Scan printed digits instead" (OCR mode). Typical non-IMEI barcodes on boxes (EAN-13/UPC product codes, alphanumeric S/N, part numbers) are rejected by format, length and Luhn.
- **(b) *#06# on another phone:** use OCR mode with a guide box. Ask the user to raise the other phone's brightness, hold ~10–20 cm away and avoid glare; the torch is usually harmful on screens and adds reflection. Voting threshold ≥3 agreeing frames. Show IMEI1/IMEI2 as they lock. Many Android OEM *#06# screens also render IMEI barcodes, so in the single-pipeline design (or a quick barcode attempt first) these give an instant exact read.
- **(c) Screenshot:** image_picker → `analyzeImage` + OCR on the file → confirm screen (section 6).
- **(d) Settings > About phone:** if it is another phone, same as (b). If it is the user's own phone, the camera cannot see its own screen, so guide the user to long-press-copy the IMEI (supported on many Settings screens) and paste it, or to take a screenshot and import it. On Android a "Open dialer *#06#" shortcut helps; on iOS give text instructions only.
- **Always:** show a confirmation step with the number formatted in groups (e.g. `35 693803 564380 9`) to make visual comparison easy. Let the user edit with live Luhn validation. Never auto-submit an OCR result without confirmation.
- **Testing matrix:** low-end Android (CameraX NV21 path), Samsung/Pixel/Xiaomi dialers for the *#06# shortcut, iPhone with iOS 15–18+, glossy vs matte box labels, dual-SIM boxes, low light (autoTorch), and dark-background labels (`invertImage: true` as an option).

### Gaps
- No authoritative source was found confirming which OEM *#06# screens show IMEI barcodes (Samsung is commonly cited but not verified this session) or whether iPhone *#06# shows any barcode.
- No field data was found on OCR accuracy against phone screens (moiré/glare) to tune the voting threshold. Treat ≥3 agreeing frames as a starting point and tune it with telemetry, e.g. a "user edited the scanned value" rate.
