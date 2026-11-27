import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../locale.dart';

/// The Pokédex's own sounds, bundled in `assets/sounds/`.
enum SoundEffect {
  /// The app starting up.
  open('assets/sounds/pokedex_modern_oeffnen.wav'),

  /// Looking up a Pokémon.
  scan('assets/sounds/pokedex_modern_scan.wav');

  const SoundEffect(this.asset);

  final String asset;
}

abstract interface class SoundEffects {
  /// Plays [effect] unless sound effects are turned off. Never throws.
  Future<void> play(SoundEffect effect);
}

/// `just_audio`-based: one player, so a new sound cuts off the previous one.
/// Kept apart from the cry player so a cry can play over the scan sound.
class JustAudioSoundEffects implements SoundEffects {
  JustAudioSoundEffects(this._enabled);

  final bool Function() _enabled;
  AudioPlayer? _player;

  @override
  Future<void> play(SoundEffect effect) async {
    if (!_enabled()) return;
    try {
      final p = _player ??= AudioPlayer();
      await p.stop();
      await p.setAsset(effect.asset);
      // play() only completes when playback ends, so don't await it.
      unawaited(p.play().catchError((Object e) => debugPrint('$e')));
    } catch (e) {
      debugPrint('Sound effect ${effect.name} failed: $e');
    }
  }

  Future<void> dispose() async => _player?.dispose();
}

final soundEffectsProvider = Provider<SoundEffects>((ref) {
  final sounds = JustAudioSoundEffects(
    () => ref.read(soundEffectsEnabledProvider),
  );
  ref.onDispose(sounds.dispose);
  return sounds;
});

/// The settings switch for the Pokédex sounds (on by default).
class SoundEffectsEnabled extends Notifier<bool> {
  static const _key = 'soundEffects';

  @override
  bool build() => ref.read(sharedPreferencesProvider).getBool(_key) ?? true;

  Future<void> set(bool on) async {
    state = on;
    await ref.read(sharedPreferencesProvider).setBool(_key, on);
  }
}

final soundEffectsEnabledProvider =
    NotifierProvider<SoundEffectsEnabled, bool>(SoundEffectsEnabled.new);
