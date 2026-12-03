// Synthesises the app's own UI sounds (spec §7.4) into assets/sfx/.
//
//   dart run tool/gen_sfx.dart
//
// Pure Dart, no Flutter. 44.1 kHz, 16-bit, mono WAV. Every clip is ≤ 400 ms
// except the ~1.2 s splash jingle. Soft and rounded: sines and triangles with
// smooth envelopes, gentle filtering, and loudness matched by RMS with a peak
// ceiling so no clip jumps out over another.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const int sampleRate = 44100;
const double twoPi = 2 * math.pi;

void main(List<String> args) {
  final outDir = Directory(args.isNotEmpty ? args.first : 'assets/sfx')..createSync(recursive: true);
  final clips = <String, List<double>>{
    'tap.wav': tap(),
    'scan_beep.wav': scanBeep(),
    'success_chime.wav': successChime(),
    'warning_tone.wav': warningTone(),
    'error_buzz.wav': errorBuzz(),
    'stamp_thud.wav': stampThud(),
    'share_whoosh.wav': shareWhoosh(),
    'refresh_pop.wav': refreshPop(),
    'coin.wav': coin(),
    'splash_jingle.wav': splashJingle(),
  };
  for (final e in clips.entries) {
    final samples = master(e.value, targetRmsDb: e.key == 'tap.wav' ? -24 : -19);
    final file = File('${outDir.path}/${e.key}');
    file.writeAsBytesSync(encodeWav(samples));
    final ms = (samples.length / sampleRate * 1000).round();
    stdout.writeln('${e.key.padRight(20)} ${ms.toString().padLeft(5)} ms  ${file.lengthSync()} bytes');
  }
}

// ---------------------------------------------------------------- building blocks

List<double> silence(double seconds) => List<double>.filled((seconds * sampleRate).round(), 0);

/// Mixes [src] into [dst] starting at [at] seconds.
void mixInto(List<double> dst, List<double> src, double at, [double gain = 1]) {
  final start = (at * sampleRate).round();
  for (var i = 0; i < src.length && start + i < dst.length; i++) {
    dst[start + i] += src[i] * gain;
  }
}

double triangle(double phase) {
  final p = phase / twoPi % 1.0;
  return 4 * (p < 0.5 ? p : 1 - p) - 1;
}

/// Attack / exponential decay envelope.
double env(double t, {double attack = 0.004, double decay = 0.12}) {
  if (t < 0) return 0;
  if (t < attack) return math.sin(t / attack * math.pi / 2);
  return math.exp(-(t - attack) / decay);
}

/// A soft bell partial stack: fundamental + quiet inharmonic overtones.
List<double> bell(double freq, double seconds, {double decay = 0.18, double attack = 0.003, double bright = 1}) {
  final n = (seconds * sampleRate).round();
  final out = List<double>.filled(n, 0);
  const partials = [
    [1.0, 1.0, 1.0],
    [2.0, 0.22, 0.6],
    [3.01, 0.07, 0.4],
    [4.17, 0.025, 0.3],
  ];
  for (var i = 0; i < n; i++) {
    final t = i / sampleRate;
    var s = 0.0;
    for (final p in partials) {
      s +=
          math.sin(twoPi * freq * p[0] * t) *
          p[1] *
          (p == partials.first ? 1 : bright) *
          env(t, attack: attack, decay: decay * p[2]);
    }
    out[i] = s;
  }
  return out;
}

/// One-pole low-pass.
List<double> lowPass(List<double> x, double cutoff) {
  final a = 1 - math.exp(-twoPi * cutoff / sampleRate);
  var y = 0.0;
  return [for (final v in x) y += a * (v - y)];
}

/// Chamberlin state-variable band-pass with a time-varying centre frequency.
List<double> bandSweep(List<double> x, double Function(double t) centre, double q) {
  var low = 0.0, band = 0.0;
  final out = List<double>.filled(x.length, 0);
  for (var i = 0; i < x.length; i++) {
    final f = 2 * math.sin(math.pi * math.min(centre(i / sampleRate), sampleRate / 6) / sampleRate);
    low += f * band;
    final high = x[i] - low - q * band;
    band += f * high;
    out[i] = band;
  }
  return out;
}

/// Deterministic white noise so regenerating gives identical files.
List<double> noise(double seconds, [int seed = 7]) {
  final r = math.Random(seed);
  return List<double>.generate((seconds * sampleRate).round(), (_) => r.nextDouble() * 2 - 1);
}

/// Short raised-cosine fades so no clip starts or ends with a click.
void fadeEdges(List<double> x, {double inMs = 1.5, double outMs = 12}) {
  final fi = (inMs / 1000 * sampleRate).round();
  final fo = (outMs / 1000 * sampleRate).round();
  for (var i = 0; i < fi && i < x.length; i++) {
    x[i] *= 0.5 - 0.5 * math.cos(math.pi * i / fi);
  }
  for (var i = 0; i < fo && i < x.length; i++) {
    x[x.length - 1 - i] *= 0.5 - 0.5 * math.cos(math.pi * i / fo);
  }
}

/// Loudness match: scale to a target RMS (over the audible part), then a soft
/// tanh ceiling at about -1.5 dBFS.
List<double> master(List<double> x, {double targetRmsDb = -19}) {
  fadeEdges(x);
  var sum = 0.0, count = 0;
  var peak = 0.0;
  for (final v in x) {
    peak = math.max(peak, v.abs());
  }
  for (final v in x) {
    if (v.abs() > peak * 0.05) {
      sum += v * v;
      count++;
    }
  }
  final rms = math.sqrt(sum / math.max(1, count));
  final target = math.pow(10, targetRmsDb / 20);
  var gain = rms == 0 ? 0 : target / rms;
  // Never let the peak go past -3 dBFS before the soft ceiling.
  if (peak * gain > 0.71) gain = 0.71 / peak;
  const ceiling = 0.84;
  return [for (final v in x) ceiling * _tanh(v * gain / ceiling)];
}

double _tanh(double v) {
  final e = math.exp(2 * v);
  return (e - 1) / (e + 1);
}

Uint8List encodeWav(List<double> samples) {
  final dataBytes = samples.length * 2;
  final b = ByteData(44 + dataBytes);
  void ascii(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      b.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  b.setUint32(4, 36 + dataBytes, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  b.setUint32(16, 16, Endian.little); // PCM chunk size
  b.setUint16(20, 1, Endian.little); // PCM
  b.setUint16(22, 1, Endian.little); // mono
  b.setUint32(24, sampleRate, Endian.little);
  b.setUint32(28, sampleRate * 2, Endian.little); // byte rate
  b.setUint16(32, 2, Endian.little); // block align
  b.setUint16(34, 16, Endian.little); // bits per sample
  ascii(36, 'data');
  b.setUint32(40, dataBytes, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    b.setInt16(44 + i * 2, (samples[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return b.buffer.asUint8List();
}

// ---------------------------------------------------------------- the clips

/// A tiny, woody tick: a fast-falling sine blip with a soft body.
List<double> tap() {
  final x = silence(0.06);
  for (var i = 0; i < x.length; i++) {
    final t = i / sampleRate;
    final f = 1400 * math.exp(-t / 0.012) + 520;
    x[i] =
        math.sin(twoPi * f * t) * env(t, attack: 0.0008, decay: 0.012) +
        0.35 * math.sin(twoPi * 260 * t) * env(t, attack: 0.001, decay: 0.02);
  }
  return lowPass(x, 5200);
}

/// Clean, round confirmation beep (G6) with a whisper of octave.
List<double> scanBeep() {
  final x = silence(0.16);
  for (var i = 0; i < x.length; i++) {
    final t = i / sampleRate;
    final e = t < 0.006 ? t / 0.006 : (t < 0.09 ? 1.0 : math.exp(-(t - 0.09) / 0.022));
    x[i] = e * (math.sin(twoPi * 1568 * t) + 0.12 * math.sin(twoPi * 3136 * t));
  }
  return x;
}

/// Two-note rising chime: C6 then G6.
List<double> successChime() {
  final x = silence(0.4);
  mixInto(x, bell(1046.5, 0.4, decay: 0.16), 0);
  mixInto(x, bell(1568.0, 0.29, decay: 0.2), 0.11, 0.9);
  return lowPass(x, 7000);
}

/// Two soft falling triangle notes: A5 → F5.
List<double> warningTone() {
  final x = silence(0.36);
  for (final (note, at) in [(880.0, 0.0), (698.5, 0.16)]) {
    final n = silence(0.2);
    for (var i = 0; i < n.length; i++) {
      final t = i / sampleRate;
      n[i] = triangle(twoPi * note * t) * env(t, attack: 0.008, decay: 0.07);
    }
    mixInto(x, n, at);
  }
  return lowPass(x, 3200);
}

/// Two low, rounded pulses — "nope" without the harsh square wave.
List<double> errorBuzz() {
  final x = silence(0.3);
  for (final at in [0.0, 0.15]) {
    final n = silence(0.13);
    for (var i = 0; i < n.length; i++) {
      final t = i / sampleRate;
      final e = (t < 0.01 ? t / 0.01 : 1.0) * math.exp(-t / 0.06);
      n[i] = e * (triangle(twoPi * 196 * t) + 0.6 * triangle(twoPi * 198.5 * t) + 0.25 * math.sin(twoPi * 98 * t));
    }
    mixInto(x, n, at);
  }
  return lowPass(x, 1400);
}

/// Rubber stamp on paper: a low falling-pitch body and a tiny papery tap.
List<double> stampThud() {
  final x = silence(0.32);
  var phase = 0.0;
  for (var i = 0; i < x.length; i++) {
    final t = i / sampleRate;
    final f = 52 + 95 * math.exp(-t / 0.03);
    phase += twoPi * f / sampleRate;
    x[i] = math.sin(phase) * env(t, attack: 0.002, decay: 0.09);
  }
  final paper = lowPass(noise(0.03, 3), 2400);
  for (var i = 0; i < paper.length; i++) {
    paper[i] *= env(i / sampleRate, attack: 0.0005, decay: 0.008);
  }
  mixInto(x, paper, 0, 0.55);
  return lowPass(x, 2200);
}

/// Airy whoosh: band-passed noise sweeping upward, swelling then fading.
List<double> shareWhoosh() {
  const len = 0.36;
  final n = noise(len, 11);
  final y = bandSweep(n, (t) => 500 * math.pow(7, t / len).toDouble(), 1.1);
  for (var i = 0; i < y.length; i++) {
    final p = i / y.length;
    y[i] *= math.pow(math.sin(math.pi * math.pow(p, 0.7)), 1.6).toDouble();
  }
  return lowPass(y, 6000);
}

/// Bubble pop: a quick upward pitch flick with a fast decay.
List<double> refreshPop() {
  final x = silence(0.12);
  var phase = 0.0;
  for (var i = 0; i < x.length; i++) {
    final t = i / sampleRate;
    final f = 380 + 620 * (1 - math.exp(-t / 0.018));
    phase += twoPi * f / sampleRate;
    x[i] = math.sin(phase) * env(t, attack: 0.0015, decay: 0.03);
  }
  return x;
}

/// Bright little coin: B5 → E6 bells, close together.
List<double> coin() {
  final x = silence(0.36);
  mixInto(x, bell(987.77, 0.1, decay: 0.05, bright: 0.6), 0, 0.8);
  mixInto(x, bell(1318.5, 0.29, decay: 0.12, bright: 0.6), 0.07);
  return lowPass(x, 8000);
}

/// Gentle pentatonic rise (G5 C6 D6 E6 G6) over a soft C/G pad, ~1.2 s.
List<double> splashJingle() {
  final x = silence(1.22);
  const notes = [783.99, 1046.5, 1174.66, 1318.51, 1567.98];
  for (var k = 0; k < notes.length; k++) {
    final last = k == notes.length - 1;
    final at = 0.02 + k * 0.12;
    mixInto(x, bell(notes[k], 1.2 - at, decay: last ? 0.42 : 0.2, bright: 0.7), at, last ? 0.95 : 0.7);
    // A slightly detuned double gives the chime a soft chorus.
    mixInto(x, bell(notes[k] * 1.003, 1.2 - at, decay: last ? 0.36 : 0.16, bright: 0.3), at + 0.004, 0.18);
  }
  final pad = silence(1.22);
  for (var i = 0; i < pad.length; i++) {
    final t = i / sampleRate;
    final e = math.sin(math.pi * math.min(1, t / 1.22)) * 0.5;
    pad[i] = e * (math.sin(twoPi * 523.25 * t) + 0.6 * math.sin(twoPi * 392 * t) + 0.3 * math.sin(twoPi * 261.63 * t));
  }
  mixInto(x, lowPass(pad, 1800), 0, 0.22);
  return lowPass(x, 7500);
}
