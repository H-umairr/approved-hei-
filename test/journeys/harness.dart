import 'dart:async';
import 'dart:io';

import 'package:approved_hai/app/app_widget.dart';
import 'package:approved_hai/app/config/app_routes.dart';
import 'package:approved_hai/app/custom_widgets/snackbars/app_snackbar.dart';
import 'package:approved_hai/app/mvvm/model/imei.dart';
import 'package:approved_hai/app/mvvm/model/result.dart';
import 'package:approved_hai/app/mvvm/view/splash/splash_view.dart';
import 'package:approved_hai/app/mvvm/view_model/news/news_view_model.dart';
import 'package:approved_hai/app/repository/apis/dirbs_bridge.dart';
import 'package:approved_hai/app/repository/apis/fx_api.dart';
import 'package:approved_hai/app/repository/apis/tax_slabs_api.dart';
import 'package:approved_hai/app/repository/apis/weboc_api.dart';
import 'package:approved_hai/app/repository/apis/weboc_api_http.dart';
import 'package:approved_hai/app/repository/check_repository.dart';
import 'package:approved_hai/app/repository/localdb/app_database.dart';
import 'package:approved_hai/app/repository/news_repository.dart';
import 'package:approved_hai/app/services/haptic_service.dart';
import 'package:approved_hai/app/services/imei_scan_source.dart';
import 'package:approved_hai/app/services/link_service.dart';
import 'package:approved_hai/app/services/log_service.dart';
import 'package:approved_hai/app/services/prefs_service.dart';
import 'package:approved_hai/app/services/request_queue.dart';
import 'package:approved_hai/app/services/share_card_service.dart';
import 'package:approved_hai/app/services/sound_service.dart';
import 'package:approved_hai/app/services/tilt_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:share_plus/share_plus.dart';

import '../helpers/fake_scan_source.dart';
import '../helpers/pump_app.dart';

export 'package:approved_hai/app/mvvm/model/imei.dart';
export 'package:approved_hai/app/mvvm/model/result.dart';
export 'package:flutter/material.dart';
export 'package:flutter_test/flutter_test.dart';

export '../helpers/fake_scan_source.dart';

String fixture(String name) => File('test/fixtures/$name').readAsStringSync();

/// A valid IMEI built from 14 digits plus its Luhn check digit.
String imeiFrom(String fourteen) {
  for (var d = 0; d <= 9; d++) {
    if (Imei.isValid('$fourteen$d')) return '$fourteen$d';
  }
  throw StateError('no check digit');
}

/// The IMEI from the developer guide (a Nokia N900 on WeBOC).
const kN900 = '356938035643809';

// ---- WeBOC -----------------------------------------------------------------

/// How the fake WeBOC answers one IMEI.
enum Weboc { found, notFound, errorAspxOnce, siteChanged, timeoutOnce, timeout, offline }

const _session = '/(S(1hiasv0olrw04x1szfwq1bo1))/Shared/MobileDeviceDutyInformation.aspx';

/// WeBOC over a [MockClient] so the real HTTP client and parser run.
/// The default answer is [Weboc.found]; set per IMEI in [modes].
class WebocSim {
  final modes = <String, Weboc>{};
  Weboc fallback = Weboc.found;

  /// IMEIs posted, in order.
  final posts = <String>[];
  final _attempts = <String, int>{};

  late final client = MockClient((req) async {
    final imei = req.method == 'POST' ? req.bodyFields[r'MobileDeviceDutyInformation$IMEI_Search'] ?? '' : '';
    if (req.method == 'GET' && req.url.path == '/Shared/MobileDeviceDutyInformation.aspx') {
      return http.Response('', 302, headers: {'location': _session});
    }
    if (req.method == 'GET' && req.url.path == _session) return _html('weboc_not_found.html');
    if (req.method != 'POST') return http.Response('?', 404);

    posts.add(imei);
    final attempt = _attempts[imei] = (_attempts[imei] ?? 0) + 1;
    switch (modes[imei] ?? fallback) {
      case Weboc.found:
        return _html('weboc_found.html');
      case Weboc.notFound:
        return _html('weboc_not_found.html');
      case Weboc.errorAspxOnce:
        return attempt == 1
            ? http.Response('', 302, headers: {'location': '/(S(1hiasv0olrw04x1szfwq1bo1))/Error.aspx'})
            : _html('weboc_found.html');
      case Weboc.siteChanged:
        return http.Response(
          fixture('weboc_found.html').replaceAll('MobileDeviceDutyInformation_Total_textBox', 'Renamed_Total'),
          200,
          headers: {'content-type': 'text/html; charset=utf-8'},
        );
      case Weboc.timeoutOnce:
        if (attempt == 1) throw TimeoutException('slow');
        return _html('weboc_found.html');
      case Weboc.timeout:
        throw TimeoutException('slow');
      case Weboc.offline:
        throw const SocketException('offline');
    }
  });

  static http.Response _html(String name) =>
      http.Response(fixture(name), 200, headers: {'content-type': 'text/html; charset=utf-8'});
}

// ---- DIRBS -----------------------------------------------------------------

/// Canned DIRBS answers, consumed in order; the last one repeats.
class FakeDirbs implements DirbsBridge {
  final answers = <Result<String>>[];
  final asked = <String>[];

  void say(String message) => answers.add(Ok(message));
  void fail(FailureKind kind) => answers.add(Err(Failure(kind)));

  @override
  Future<Result<String>> check(BuildContext context, String imei) async {
    asked.add(imei);
    if (answers.isEmpty) return const Err(Failure(FailureKind.captchaCancelled));
    return answers.length == 1 ? answers.first : answers.removeAt(0);
  }
}

const kCompliant = 'IMEI is compliant (PTA Approved/Registered). Buy/sell at your own risk.';
const kNonCompliant = 'IMEI is non-compliant and will be blocked. Please register within 60 days.';
const kCloned = 'This IMEI has been identified as duplicated/cloned and will be blocked.';
const kUnmapped = 'Shukriya. Aap ki darkhwast mausool ho gayi hai, jawab jald.';

// ---- sharing ---------------------------------------------------------------

class FakeShare extends ShareCardService {
  final shared = <String>[];
  @override
  Future<List<int>> capture(GlobalKey boundaryKey) async => [0];
  @override
  Future<File> save(List<int> png, {required String name}) async =>
      File('${Directory.systemTemp.path}/$name.png')..writeAsBytesSync(png);
  @override
  Future<ShareResult> shareImage(File file, {required String text, Rect? origin}) async {
    shared.add(text);
    return const ShareResult('ok', ShareResultStatus.success);
  }
}

// ---- the world -------------------------------------------------------------

/// One persona's phone: the real app with faked network, camera, links and
/// share sheet, and a fresh in-memory database.
class Journey {
  Journey() {
    LinkService.launcher = (uri) async {
      links.add(uri.toString());
      return true;
    };
    SoundService.debugOnPlay = sounds.add;
  }

  final weboc = WebocSim();
  final dirbs = FakeDirbs();
  final scan = FakeScanSourceFactory();
  final share = FakeShare();
  final links = <String>[];
  final articles = <Uri>[];
  final sounds = <Sfx>[];
  final haptics = <String>[];
  final queueGaps = <Duration>[];
  String? clipboard;

  /// Fake wall clock for the request queue; waits advance it.
  DateTime clock = DateTime(2026, 12, 3, 10);

  late final PrefsService prefs;
  late final AppDatabase db;
  late final ProviderContainer container;

  /// Served as the GitHub-hosted `tax_slabs.json`; null = server down.
  String? slabsJson;
  final slabsRequests = <Uri>[];

  /// Feeds served for the News tab, by URL substring.
  final rss = <String, String>{
    'propakistani': fixture('rss/propakistani.xml'),
    'phoneworld': fixture('rss/phoneworld.xml'),
    'techjuice': fixture('rss/techjuice.xml'),
    'tribune': fixture('rss/tribune.xml'),
  };

  Future<void> boot(
    WidgetTester tester, {
    bool onboarded = true,
    Map<String, Object> prefsValues = const {},
    double textScale = 1,
    Brightness brightness = Brightness.light,
    bool sound = true,
    bool hapticsOn = true,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
      LinkService.launcher = (uri) async => true;
      SoundService.debugOnPlay = null;
      AppSnackbar.reset();
    });
    rootBundle.clear();
    SplashView.floor = const Duration(milliseconds: 100);
    HapticService.enabled = hapticsOn;
    SoundService.enabled = sound;
    AppSnackbar.reset();

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      switch (call.method) {
        case 'HapticFeedback.vibrate':
          haptics.add(call.arguments as String? ?? '');
        case 'Clipboard.getData':
          return clipboard == null ? null : {'text': clipboard};
        case 'Clipboard.setData':
          clipboard = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });

    prefs = await testPrefs({'onboarded': onboarded, 'sound': sound, 'haptics': hapticsOn, ...prefsValues});
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        appDatabaseProvider.overrideWithValue(db),
        deviceTiltProvider.overrideWith((ref) => const Stream<Offset>.empty()),
        webocApiProvider.overrideWithValue(HttpWebocApi(client: weboc.client)),
        dirbsBridgeProvider.overrideWithValue(dirbs),
        imeiScanSourceFactoryProvider.overrideWithValue(scan),
        shareCardServiceProvider.overrideWithValue(share),
        articleLauncherProvider.overrideWithValue((uri) async {
          articles.add(uri);
          return true;
        }),
        requestQueueProvider.overrideWithValue(
          RequestQueue(
            now: () => clock,
            wait: (d) async {
              queueGaps.add(d);
              clock = clock.add(d);
            },
          ),
        ),
        taxSlabsHttpClientProvider.overrideWithValue(
          MockClient((req) async {
            slabsRequests.add(req.url);
            final body = slabsJson;
            return body == null ? http.Response('down', 503) : http.Response(body, 200);
          }),
        ),
        fxHttpClientProvider.overrideWithValue(
          MockClient((_) async => http.Response('{"date":"2026-12-03","usd":{"pkr":276.42}}', 200)),
        ),
        newsHttpClientProvider.overrideWithValue(
          MockClient((req) async {
            for (final e in rss.entries) {
              if (req.url.toString().contains(e.key)) {
                return http.Response(e.value, 200, headers: {'content-type': 'application/rss+xml; charset=utf-8'});
              }
            }
            return http.Response('', 404);
          }),
        ),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
      container.dispose();
      await db.close();
    });

    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const ApprovedHaiApp()));
    await settle(tester, 8);
  }

  GoRouter get router => container.read(routerProvider);

  /// Lets real async work (Drift, HTTP mocks) and the fake clock both move.
  Future<void> settle(WidgetTester tester, [int frames = 10]) async {
    for (var i = 0; i < frames; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  /// Brings [f] on screen. A lazy list builds only rows near the viewport,
  /// so a row further down is scrolled to in the top-most vertical list first.
  Future<void> reveal(WidgetTester tester, Finder f) async {
    if (f.evaluate().isEmpty) {
      final lists = find.byWidgetPredicate(
        (w) => w is Scrollable && axisDirectionToAxis(w.axisDirection) == Axis.vertical,
      );
      await tester.scrollUntilVisible(f, 250, scrollable: lists.last);
    }
    await tester.ensureVisible(f);
  }

  Future<void> tapKey(WidgetTester tester, String key, {int frames = 10}) async {
    final f = find.byKey(Key(key));
    await reveal(tester, f);
    await tester.pump();
    await tester.tap(f);
    await settle(tester, frames);
  }

  Future<void> tapText(WidgetTester tester, String text, {int frames = 10}) async {
    final f = find.text(text).last;
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f);
    await settle(tester, frames);
  }

  /// Types on Home and taps "Check karein".
  Future<void> checkFromHome(WidgetTester tester, String imei, {int frames = 16}) async {
    await tester.enterText(find.byKey(const Key('imeiField')), imei);
    await tester.pump();
    // The keyboard's Go key runs the same check as the button.
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await settle(tester, frames);
  }

  /// On a result, opens the DIRBS bridge and waits for the stamp.
  Future<void> checkPta(WidgetTester tester) => tapKey(tester, 'ptaButton', frames: 14);

  Future<void> go(WidgetTester tester, String location, {int frames = 10}) async {
    router.go(location);
    await settle(tester, frames);
  }

  Future<void> push(WidgetTester tester, String location, {int frames = 10}) async {
    unawaited(router.push(location));
    await settle(tester, frames);
  }

  Future<T> run<T>(WidgetTester tester, Future<T> Function() f) async => (await tester.runAsync(f)) as T;

  CheckRepository get repo => container.read(checkRepositoryProvider);

  Future<void> initLog(WidgetTester tester) => tester.runAsync(() async {
    final dir = await Directory.systemTemp.createTemp('journey_log');
    await LogService.resetForTest();
    await LogService.init(directory: dir);
  });

  Future<String> readLog(WidgetTester tester) async => (await tester.runAsync(() async {
    final files = await LogService.files();
    return files.map((f) => f.readAsStringSync()).join();
  }))!;
}
