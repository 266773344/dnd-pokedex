import 'dart:async';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/species.dart';

/// Long-lived disk cache for artwork and cries, so everything that was loaded
/// once keeps working without internet (e.g. at the gaming table).
final mediaCacheManager = CacheManager(
  Config(
    'pokedexMedia',
    stalePeriod: const Duration(days: 365),
    maxNrOfCacheObjects: 5000,
  ),
);

/// Downloads media for [species] in the background (artwork and cries).
Future<void> prefetchSpecies(Iterable<Species> species) => downloadAll([
  for (final s in species) ...[s.artworkUrl, ?s.cryUrl, ?s.legacyCryUrl],
]);

/// Downloads [urls] that aren't cached yet, a few at a time. Reports progress
/// as (done, total). Failures are skipped; the file is retried next time.
Future<void> downloadAll(
  List<String> urls, {
  void Function(int done, int total)? onProgress,
  int parallel = 6,
}) async {
  var next = 0;
  var done = 0;
  Future<void> worker() async {
    while (next < urls.length) {
      final url = urls[next++];
      try {
        if (await mediaCacheManager.getFileFromCache(url) == null) {
          await mediaCacheManager.downloadFile(url);
        }
      } catch (_) {
        // Offline or missing file: ignore, it'll be fetched on demand.
      }
      onProgress?.call(++done, urls.length);
    }
  }

  await Future.wait(List.generate(parallel, (_) => worker()));
}

/// Set to false in tests.
final mediaPrefetchEnabledProvider = Provider<bool>((ref) => true);
