// Generates the placeholder board sound effects (docs/ux/board.md §6):
// pure-Dart synthesis to 16-bit mono WAV, then macOS `afconvert` to AAC
// (.m4a). Re-run after changing a recipe:
//
//   dart run tools/gen_placeholder_sfx.dart
//
// All sounds: soft attack (≥ 3 ms), no harsh highs, peak exactly −12 dBFS.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const sampleRate = 22050;

/// Peak amplitude: −12 dBFS.
final double peak = math.pow(10, -12 / 20).toDouble();

/// A mutable mono buffer of `ms` milliseconds.
class Buffer {
  Buffer(int ms) : samples = Float64List(ms * sampleRate ~/ 1000);

  final Float64List samples;

  int get length => samples.length;

  /// Adds [fn] (seconds since its start → sample) from [atMs] for [ms].
  void add(double atMs, double ms, double Function(double t) fn) {
    final start = (atMs * sampleRate / 1000).round();
    final count = (ms * sampleRate / 1000).round();
    for (var i = 0; i < count && start + i < length; i++) {
      samples[start + i] += fn(i / sampleRate);
    }
  }

  /// Scales so the loudest sample is [level] (of full scale) and applies a
  /// short fade-out so nothing clicks at the end.
  void normalize(double level) {
    var max = 0.0;
    for (final s in samples) {
      max = math.max(max, s.abs());
    }
    if (max == 0) return;
    final fade = math.min(length, sampleRate * 15 ~/ 1000);
    for (var i = 0; i < length; i++) {
      var g = level / max;
      final fromEnd = length - 1 - i;
      if (fromEnd < fade) g *= fromEnd / fade;
      samples[i] *= g;
    }
  }

  Uint8List toWav() {
    final data = ByteData(44 + length * 2);
    void str(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        data.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    data.setUint32(4, 36 + length * 2, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    data
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little) // PCM
      ..setUint16(22, 1, Endian.little) // mono
      ..setUint32(24, sampleRate, Endian.little)
      ..setUint32(28, sampleRate * 2, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little);
    str(36, 'data');
    data.setUint32(40, length * 2, Endian.little);
    for (var i = 0; i < length; i++) {
      final v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
      data.setInt16(44 + i * 2, v, Endian.little);
    }
    return data.buffer.asUint8List();
  }
}

const double twoPi = 2 * math.pi;

/// Attack (linear, [attackMs]) + exponential decay ([decayMs] to ~5 %).
double env(double t, {required double decayMs, double attackMs = 3}) {
  final a = attackMs / 1000;
  if (t < a) return t / a;
  return math.exp(-3 * (t - a) / (decayMs / 1000));
}

/// Wooden knock: fundamental + inharmonic partial, fast decay.
double Function(double) woodblock(double f, double decayMs) =>
    (t) =>
        env(t, decayMs: decayMs) *
        (math.sin(twoPi * f * t) +
            0.35 * math.sin(twoPi * f * 2.7 * t) * math.exp(-t * 60));

/// Bell: a few inharmonic partials with longer decay on the fundamental.
double Function(double) bell(double f, double decayMs) =>
    (t) =>
        env(t, attackMs: 4, decayMs: decayMs) *
        (math.sin(twoPi * f * t) +
            0.3 * math.sin(twoPi * f * 2.76 * t) * math.exp(-t * 18) +
            0.12 * math.sin(twoPi * f * 5.4 * t) * math.exp(-t * 30));

/// Marimba: warm fundamental + soft 4th harmonic.
double Function(double) marimba(double f, double decayMs) =>
    (t) =>
        env(t, attackMs: 5, decayMs: decayMs) *
        (math.sin(twoPi * f * t) + 0.2 * math.sin(twoPi * f * 4 * t));

/// Sine sweep from [f0] to [f1] over [ms] (phase-continuous).
double Function(double) sweep(
  double f0,
  double f1,
  double ms, {
  double vibratoHz = 0,
  double vibratoDepth = 0,
}) {
  final dur = ms / 1000;
  return (t) {
    final k = (f1 - f0) / dur;
    final phase = twoPi * (f0 * t + k * t * t / 2);
    final vib = vibratoDepth == 0
        ? 0.0
        : vibratoDepth / vibratoHz * math.sin(twoPi * vibratoHz * t);
    final e = math.min(1, t / 0.005) * math.max(0, 1 - t / dur);
    return e * math.sin(phase + twoPi * vib);
  };
}

/// Low-passed noise with a rise/fall envelope ([riseMs] then down).
double Function(double) swish(double ms, {double riseMs = 40, int seed = 1}) {
  final random = math.Random(seed);
  var y = 0.0;
  final dur = ms / 1000;
  final rise = riseMs / 1000;
  return (t) {
    // One-pole low-pass keeps it soft (no harsh highs).
    y += 0.12 * ((random.nextDouble() * 2 - 1) - y);
    final e = t < rise ? t / rise : math.max(0, 1 - (t - rise) / (dur - rise));
    return e * y * 3;
  };
}

double note(String name) {
  const semis = {'C': -9, 'D': -7, 'E': -5, 'F': -4, 'G': -2, 'A': 0, 'B': 2};
  final octave = int.parse(name.substring(1));
  final n = semis[name[0]]! + (octave - 4) * 12;
  return 440 * math.pow(2, n / 12).toDouble();
}

/// Recipes, keyed by sound id (manifest key).
final Map<String, Buffer Function()> recipes = {
  'sfx.board.select': () => Buffer(120)..add(0, 120, woodblock(1200, 60)),
  'sfx.board.move': () => Buffer(170)..add(0, 170, woodblock(600, 90)),
  'sfx.board.capture': () => Buffer(260)
    ..add(0, 120, sweep(300, 900, 120))
    ..add(90, 150, (t) => 0.35 * swish(150, riseMs: 20, seed: 3)(t)),
  'sfx.board.castle': () => Buffer(420)
    ..add(0, 140, woodblock(600, 90))
    ..add(100, 140, woodblock(750, 90))
    ..add(200, 220, (t) => 0.45 * bell(note('G6'), 180)(t)),
  'sfx.board.promote': () {
    final b = Buffer(450);
    for (final (i, n) in const ['C6', 'E6', 'G6'].indexed) {
      b.add(i * 120.0, 450 - i * 120.0, bell(note(n), 220));
    }
    return b..add(
      60,
      390,
      (t) =>
          0.12 *
          math.sin(twoPi * note('C7') * t) *
          (0.5 + 0.5 * math.sin(twoPi * 14 * t)) *
          env(t, attackMs: 40, decayMs: 300),
    );
  },
  'sfx.board.check': () => Buffer(320)
    ..add(0, 160, marimba(note('G4'), 140))
    ..add(150, 170, marimba(note('C5'), 160)),
  'sfx.board.bounce': () =>
      Buffer(210)
        ..add(0, 200, sweep(250, 180, 200, vibratoHz: 12, vibratoDepth: 6)),
  'sfx.board.return': () => Buffer(160)..add(0, 150, swish(150, seed: 5)),
  'sfx.board.wiggle': () => Buffer(150)
    ..add(0, 60, woodblock(400, 40))
    ..add(90, 60, woodblock(400, 40)),
  'sfx.board.hint': () {
    final b = Buffer(350);
    const notes = ['C6', 'D6', 'E6', 'G6', 'A6', 'C7'];
    for (final (i, n) in notes.indexed) {
      b.add(i * 45.0, 350 - i * 45.0, (t) => 0.7 * bell(note(n), 120)(t));
    }
    return b;
  },
  'sfx.board.win': () {
    final b = Buffer(1200);
    const notes = ['C5', 'E5', 'G5', 'C6', 'E6'];
    for (final (i, n) in notes.indexed) {
      b.add(i * 120.0, 1200 - i * 120.0, marimba(note(n), 260));
    }
    return b..add(300, 900, (t) => 0.25 * swish(900, riseMs: 400, seed: 9)(t));
  },
  'sfx.board.draw': () {
    final b = Buffer(900);
    for (final n in const ['F4', 'A4', 'C5']) {
      b.add(0, 380, (t) => 0.6 * marimba(note(n), 300)(t));
    }
    for (final n in const ['C5', 'E5', 'G5']) {
      b.add(350, 550, (t) => 0.6 * marimba(note(n), 450)(t));
    }
    return b;
  },

  // Lesson sounds (docs/ux/lesson.md §12).
  'sfx.lesson.play': () => Buffer(260)
    ..add(0, 120, sweep(400, 800, 120))
    ..add(60, 190, (t) => 0.4 * swish(190, riseMs: 50, seed: 11)(t)),
  'sfx.lesson.found': () => Buffer(240)..add(0, 240, bell(note('E6'), 200)),
  'sfx.lesson.carrot': () => Buffer(160)
    ..add(0, 30, (t) => 0.5 * swish(30, riseMs: 5, seed: 13)(t))
    ..add(10, 140, woodblock(700, 80)),
  'sfx.lesson.task_done': () {
    final b = Buffer(420);
    for (final (i, n) in const ['C5', 'E5', 'G5'].indexed) {
      b.add(i * 110.0, 420 - i * 110.0, marimba(note(n), 200));
    }
    return b;
  },
  'sfx.lesson.demo_tap': () =>
      Buffer(60)..add(0, 60, (t) => 0.5 * woodblock(1000, 30)(t)),
  'sfx.lesson.star.1': () => Buffer(350)..add(0, 350, bell(note('G5'), 260)),
  'sfx.lesson.star.2': () => Buffer(350)..add(0, 350, bell(note('B5'), 260)),
  'sfx.lesson.star.3': () => Buffer(350)..add(0, 350, bell(note('D6'), 260)),
  'sfx.lesson.complete': () {
    final b = Buffer(1400);
    const notes = ['C5', 'E5', 'G5', 'C6', 'E6'];
    for (final (i, n) in notes.indexed) {
      b.add(i * 130.0, 1400 - i * 130.0, marimba(note(n), 300));
    }
    return b..add(
      400,
      1000,
      (t) => 0.25 * swish(1000, riseMs: 500, seed: 17)(t),
    );
  },

  // Map and UI sounds (docs/ux/map.md §11).
  'sfx.ui.tap': () => Buffer(90)
    ..add(
      0,
      80,
      (t) => env(t, decayMs: 50) * math.sin(twoPi * 500 * t),
    ),
  'sfx.map.sleeping': () => Buffer(420)
    ..add(0, 150, (t) => 0.6 * swish(150, riseMs: 30, seed: 19)(t))
    ..add(
      150,
      250,
      (t) =>
          0.35 * math.sin(twoPi * 90 * t) * math.sin(math.pi * t / 0.25).abs(),
    ),
  'sfx.map.locked': () => Buffer(220)
    ..add(0, 80, woodblock(500, 50))
    ..add(110, 80, woodblock(500, 50)),
  'sfx.map.hop': () => Buffer(90)..add(0, 80, sweep(600, 900, 80)),
  'sfx.map.wake': () {
    final b = Buffer(1000);
    for (final (i, n) in const ['C6', 'E6', 'G6', 'C7'].indexed) {
      b.add(i * 120.0, 1000 - i * 120.0, (t) => 0.7 * bell(note(n), 260)(t));
    }
    for (var i = 0; i < 4; i++) {
      b.add(
        560 + i * 90.0,
        70,
        (t) => 0.3 * sweep(2200, 2900, 70)(t),
      );
    }
    return b;
  },
};

Future<void> main(List<String> args) async {
  final outDir = Directory('assets/audio/sfx')..createSync(recursive: true);
  final tmp = Directory.systemTemp.createTempSync('chess_paws_sfx');
  try {
    for (final MapEntry(key: id, value: recipe) in recipes.entries) {
      final buffer = recipe()..normalize(peak);
      final wav = File('${tmp.path}/$id.wav')..writeAsBytesSync(buffer.toWav());
      final out = '${outDir.path}/$id.m4a';
      final result = await Process.run('afconvert', [
        '-f',
        'm4af',
        '-d',
        'aac',
        '-b',
        '32000',
        wav.path,
        out,
      ]);
      if (result.exitCode != 0) {
        stderr.writeln('afconvert failed for $id: ${result.stderr}');
        exitCode = 1;
        return;
      }
      stdout.writeln('$out (${File(out).lengthSync()} bytes)');
    }
  } finally {
    tmp.deleteSync(recursive: true);
  }
}
