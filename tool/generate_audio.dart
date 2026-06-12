// Synthesizes all bundled audio as 16-bit mono WAVs. Run once:
//   dart run tool/generate_audio.dart
// Royalty-free by construction; swap files for recordings any time.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const sampleRate = 44100;

void main() {
  final rng = Random(42); // fixed seed -> reproducible assets
  final ambient = <String, List<double>>{
    'rain': pinkishNoise(rng, seconds: 12),
    'ocean': swellNoise(rng, seconds: 16, swellHz: 0.12),
    'white_noise': whiteNoise(rng, seconds: 10),
    'fire_crackle': crackle(rng, seconds: 12),
    'wind': swellNoise(rng, seconds: 14, swellHz: 0.25),
    'void_whispers': deepHum(seconds: 16),
  };
  final alarms = <String, List<double>>{
    'soft_bells': bells(seconds: 8, baseHz: 660),
    'low_chant': chant(seconds: 8),
    'chimes': bells(seconds: 8, baseHz: 1320),
  };
  ambient.forEach(
      (name, samples) => writeWav('assets/audio/ambient/$name.wav', samples));
  alarms.forEach(
      (name, samples) => writeWav('assets/audio/alarm/$name.wav', samples));
  stdout.writeln('Wrote ${ambient.length + alarms.length} WAV files.');
}

List<double> whiteNoise(Random rng, {required int seconds}) =>
    List.generate(
        seconds * sampleRate, (_) => (rng.nextDouble() * 2 - 1) * 0.4);

/// Low-passed noise: softer, rain-like hiss.
List<double> pinkishNoise(Random rng, {required int seconds}) {
  var last = 0.0;
  return List.generate(seconds * sampleRate, (_) {
    last = 0.95 * last + 0.05 * (rng.nextDouble() * 2 - 1);
    return last * 4.0;
  });
}

/// Noise with a slow amplitude swell: ocean (slow) or wind (faster).
List<double> swellNoise(Random rng,
    {required int seconds, required double swellHz}) {
  var last = 0.0;
  return List.generate(seconds * sampleRate, (i) {
    last = 0.98 * last + 0.02 * (rng.nextDouble() * 2 - 1);
    final swell = 0.55 + 0.45 * sin(2 * pi * swellHz * i / sampleRate);
    return last * 6.0 * swell;
  });
}

/// Sparse pops over a soft bed: fire crackle.
List<double> crackle(Random rng, {required int seconds}) {
  var last = 0.0;
  var burst = 0.0;
  return List.generate(seconds * sampleRate, (_) {
    last = 0.9 * last + 0.1 * (rng.nextDouble() * 2 - 1);
    if (rng.nextInt(8000) == 0) burst = 0.9;
    burst *= 0.9995;
    final pop = burst > 0.01 ? (rng.nextDouble() * 2 - 1) * burst : 0.0;
    return ((last * 1.5 + pop).clamp(-1.0, 1.0)) * 0.5;
  });
}

/// Layered low sines: the deep hum of the void.
List<double> deepHum({required int seconds}) =>
    List.generate(seconds * sampleRate, (i) {
      final t = i / sampleRate;
      final v = 0.5 * sin(2 * pi * 55 * t) +
          0.3 * sin(2 * pi * 82.5 * t) +
          0.2 * sin(2 * pi * 36.7 * t + sin(2 * pi * 0.1 * t));
      return v * 0.45;
    });

/// Decaying plucks restriking every 2s: bells (660Hz) / chimes (1320Hz).
List<double> bells({required int seconds, required double baseHz}) =>
    List.generate(seconds * sampleRate, (i) {
      final t = (i / sampleRate) % 2.0;
      final env = exp(-3.0 * t);
      final v =
          sin(2 * pi * baseHz * t) + 0.5 * sin(2 * pi * baseHz * 2.01 * t);
      return v * env * 0.35;
    });

/// Slow swelling low triad: a sleepy chant.
List<double> chant({required int seconds}) =>
    List.generate(seconds * sampleRate, (i) {
      final t = i / sampleRate;
      final swell = 0.5 + 0.5 * sin(2 * pi * 0.25 * t - pi / 2);
      final v = sin(2 * pi * 110 * t) +
          0.7 * sin(2 * pi * 138.6 * t) +
          0.5 * sin(2 * pi * 164.8 * t);
      return v * swell * 0.22;
    });

void writeWav(String path, List<double> samples) {
  final file = File(path)..createSync(recursive: true);
  final dataLen = samples.length * 2;
  final bytes = BytesBuilder();
  void str(String s) => bytes.add(s.codeUnits);
  void u32(int v) => bytes.add(
      Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little));
  void u16(int v) => bytes.add(
      Uint8List(2)..buffer.asByteData().setUint16(0, v, Endian.little));
  str('RIFF');
  u32(36 + dataLen);
  str('WAVE');
  str('fmt ');
  u32(16);
  u16(1); // PCM
  u16(1); // mono
  u32(sampleRate);
  u32(sampleRate * 2); // byte rate
  u16(2); // block align
  u16(16); // bits per sample
  str('data');
  u32(dataLen);
  final pcm = Int16List(samples.length);
  for (var i = 0; i < samples.length; i++) {
    pcm[i] = (samples[i].clamp(-1.0, 1.0) * 32767).round();
  }
  bytes.add(pcm.buffer.asUint8List());
  file.writeAsBytesSync(bytes.toBytes());
}
