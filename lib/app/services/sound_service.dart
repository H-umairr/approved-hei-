import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Our own synthesized clips (tool/gen_sfx.py), preloaded into low-latency pools.
enum Sfx {
  tap('tap.wav', 0.35),
  scanBeep('scan_beep.wav', 0.8),
  success('success_chime.wav', 0.8),
  warning('warning_tone.wav', 0.75),
  error('error_buzz.wav', 0.7),
  stamp('stamp_thud.wav', 0.9),
  share('share_whoosh.wav', 0.7),
  refresh('refresh_pop.wav', 0.6),
  coin('coin.wav', 0.7),
  jingle('splash_jingle.wav', 0.7);

  const Sfx(this.file, this.volume);
  final String file;
  final double volume;
}

/// Plays short UI sounds. The iOS audio session is "ambient" (mixes with the
/// user's music and respects the silent switch). Missing files are ignored.
abstract final class SoundService {
  /// Mirrors the Sound toggle in Settings.
  static bool enabled = true;

  static final Map<Sfx, AudioPool> _pools = {};

  static Future<void> preload() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers, respectSilence: true).build(),
      );
    } catch (e) {
      debugPrint('sound: audio context not set ($e)');
    }
    await Future.wait(
      Sfx.values.map((s) async {
        try {
          _pools[s] = await AudioPool.createFromAsset(
            path: 'sfx/${s.file}',
            maxPlayers: s == Sfx.tap ? 4 : 2,
            playerMode: PlayerMode.lowLatency,
          );
        } catch (e) {
          debugPrint('sound: ${s.file} not loaded ($e)');
        }
      }),
    );
  }

  /// Sees every sound that would play (journey 29); null outside tests.
  @visibleForTesting
  static void Function(Sfx s)? debugOnPlay;

  static void play(Sfx s) {
    if (!enabled) return;
    debugOnPlay?.call(s);
    final pool = _pools[s];
    if (pool == null) return;
    unawaited(pool.start(volume: s.volume).then((_) {}, onError: (Object e) => debugPrint('sound: $e')));
  }
}
