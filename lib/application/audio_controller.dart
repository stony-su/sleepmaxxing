import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

class AmbientSound {
  final String id;
  final String name;
  final String asset;
  const AmbientSound(
      {required this.id, required this.name, required this.asset});
}

const ambientSounds = [
  AmbientSound(
      id: 'rain', name: 'Rain', asset: 'assets/audio/ambient/rain.wav'),
  AmbientSound(
      id: 'ocean', name: 'Ocean', asset: 'assets/audio/ambient/ocean.wav'),
  AmbientSound(
      id: 'white_noise',
      name: 'White Noise',
      asset: 'assets/audio/ambient/white_noise.wav'),
  AmbientSound(
      id: 'fire_crackle',
      name: 'Fire Crackle',
      asset: 'assets/audio/ambient/fire_crackle.wav'),
  AmbientSound(
      id: 'wind', name: 'Wind', asset: 'assets/audio/ambient/wind.wav'),
  AmbientSound(
      id: 'void_whispers',
      name: 'Void Whispers',
      asset: 'assets/audio/ambient/void_whispers.wav'),
];

/// Fade-out options for the pre-sleep sheet; null = all night (spec §3.4).
const fadeOptions = <Duration?>[
  Duration(minutes: 15),
  Duration(minutes: 30),
  Duration(minutes: 60),
  null,
];

/// Volume multiplier [0..1] for a fade timer: full until 2 minutes before
/// [total], then linear to silence. Pure — unit tested.
double fadeMultiplier({required Duration elapsed, required Duration total}) {
  const fadeWindow = Duration(minutes: 2);
  final fadeStart = total - fadeWindow;
  if (elapsed <= fadeStart) return 1;
  if (elapsed >= total) return 0;
  return 1 - (elapsed - fadeStart).inMilliseconds / fadeWindow.inMilliseconds;
}

class AudioState {
  final String? playingId;
  final double volume;
  final Duration? fade; // null = all night

  const AudioState({this.playingId, this.volume = 0.8, this.fade});

  AudioState copyWith({
    String? Function()? playingId,
    double? volume,
    Duration? Function()? fade,
  }) =>
      AudioState(
        playingId: playingId == null ? this.playingId : playingId(),
        volume: volume ?? this.volume,
        fade: fade == null ? this.fade : fade(),
      );
}

class AudioController extends Notifier<AudioState> {
  final AudioPlayer _player = AudioPlayer();
  Timer? _fadeTicker;
  DateTime? _playStartedAt;

  @override
  AudioState build() {
    ref.onDispose(() {
      _fadeTicker?.cancel();
      _player.dispose();
    });
    return const AudioState();
  }

  Future<void> play(AmbientSound sound) async {
    await _player.setAsset(sound.asset);
    await _player.setLoopMode(LoopMode.one);
    await _player.setVolume(state.volume);
    _playStartedAt = DateTime.now();
    _startFadeTicker();
    _player.play();
    state = state.copyWith(playingId: () => sound.id);
  }

  Future<void> stop() async {
    _fadeTicker?.cancel();
    await _player.stop();
    state = state.copyWith(playingId: () => null);
  }

  Future<void> setVolume(double v) async {
    await _player.setVolume(v);
    state = state.copyWith(volume: v);
  }

  void setFade(Duration? fade) {
    state = state.copyWith(fade: () => fade);
    _startFadeTicker();
  }

  void _startFadeTicker() {
    _fadeTicker?.cancel();
    final total = state.fade;
    if (total == null || _playStartedAt == null) return;
    _fadeTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final elapsed = DateTime.now().difference(_playStartedAt!);
      final mult = fadeMultiplier(elapsed: elapsed, total: total);
      _player.setVolume(state.volume * mult);
      if (mult == 0) stop();
    });
  }
}

final audioControllerProvider =
    NotifierProvider<AudioController, AudioState>(AudioController.new);
