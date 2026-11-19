import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../data/models/cry_spec.dart';
import '../../data/models/species.dart';
import '../media_cache.dart';

/// What to play: one or two cry files, optionally pitched/sped up. Custom
/// Pokémon get generated cries by layering and transforming real ones.
@immutable
class CrySource {
  /// [urls] holds one or two files (two are layered).
  const CrySource(this.urls, {this.pitch = 1, this.speed = 1});

  final List<String> urls;
  final double pitch;
  final double speed;

  /// The species' own cry, or its original Gen 1–5 cry if [legacy].
  /// Custom species play their generated cry.
  static CrySource? of(Species species, {bool legacy = false}) {
    if (species.crySpec case final spec?) return fromSpec(spec);
    final url = legacy ? species.legacyCryUrl : species.cryUrl;
    return url == null ? null : CrySource([url]);
  }

  static CrySource fromSpec(CrySpec spec) => CrySource(
    [for (final b in spec.bases) Species.modernCryUrl(b)],
    pitch: spec.pitch,
    speed: spec.speed,
  );

  factory CrySource.fromJson(Map<String, dynamic> json) => CrySource(
    [...(json['urls'] as List).cast<String>()],
    pitch: (json['pitch'] as num?)?.toDouble() ?? 1,
    speed: (json['speed'] as num?)?.toDouble() ?? 1,
  );

  Map<String, dynamic> toJson() => {
    'urls': urls,
    'pitch': pitch,
    'speed': speed,
  };

  @override
  bool operator ==(Object other) =>
      other is CrySource &&
      listEquals(other.urls, urls) &&
      other.pitch == pitch &&
      other.speed == speed;

  @override
  int get hashCode => Object.hash(Object.hashAll(urls), pitch, speed);

  @override
  String toString() => 'CrySource($urls, pitch: $pitch, speed: $speed)';
}

abstract interface class CryPlayer {
  /// Plays [source], stopping whatever was playing. Completes once playback
  /// has started (not when it ends).
  Future<void> play(CrySource source);

  Future<void> stop();
}

/// `just_audio`-based player. Files come from [mediaCacheManager], so each
/// cry is downloaded once and then plays offline.
class JustAudioCryPlayer implements CryPlayer {
  final _players = [AudioPlayer(), AudioPlayer()];

  @override
  Future<void> play(CrySource source) async {
    await stop();
    final files = await Future.wait(
      source.urls.map(mediaCacheManager.getSingleFile),
    );
    for (var i = 0; i < files.length; i++) {
      final p = _players[i];
      await p.setFilePath(files[i].path);
      await p.setSpeed(source.speed);
      await p.setPitch(source.pitch);
      // Layered cries: second voice a bit quieter.
      await p.setVolume(i == 0 ? 1 : 0.7);
    }
    for (var i = 0; i < files.length; i++) {
      // play() only completes when playback ends, so don't await it.
      unawaited(_players[i].play());
    }
  }

  @override
  Future<void> stop() async {
    for (final p in _players) {
      await p.stop();
    }
  }

  Future<void> dispose() async {
    for (final p in _players) {
      await p.dispose();
    }
  }
}

final cryPlayerProvider = Provider<CryPlayer>((ref) {
  final player = JustAudioCryPlayer();
  ref.onDispose(player.dispose);
  return player;
});
