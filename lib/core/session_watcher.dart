import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models/dex_entry.dart';
import '../data/repositories/dex_repository.dart';
import '../data/repositories/catalog_repository.dart';
import '../l10n/gen/app_localizations.dart';
import 'audio/cry_player.dart';
import 'locale.dart';
import 'media_cache.dart';
import 'notifications.dart';
import 'session.dart';

/// Detected changes between two dex snapshots, for players' notifications.
List<(String key, DexLevel level)> dexDiscoveries(
  Map<String, DexEntry> before,
  Map<String, DexEntry> after,
) => [
  for (final MapEntry(:key, value: e) in after.entries)
    if (before[key] == null ||
        (before[key]!.level == DexLevel.seen && e.level == DexLevel.caught))
      (key, e.level),
];

/// Wraps the signed-in part of the app:
/// - tells players about newly revealed Pokémon (snackbar in foreground,
///   system notification in background),
/// - drops the campaign locally when this device was removed from it.
class SessionWatcher extends ConsumerStatefulWidget {
  const SessionWatcher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SessionWatcher> createState() => _SessionWatcherState();
}

class _SessionWatcherState extends ConsumerState<SessionWatcher> {
  @override
  void initState() {
    super.initState();
    DiscoveryNotifications.requestPermission();
  }

  void _onDexChanged(
    AsyncValue<Map<String, DexEntry>>? prev,
    AsyncValue<Map<String, DexEntry>> next,
  ) {
    final before = prev?.value;
    final after = next.value;
    _prefetch(before, after);
    // Skip the initial load and the DM's own changes.
    if (before == null || after == null || ref.read(isDmProvider)) return;
    final found = dexDiscoveries(before, after);
    if (found.isEmpty) return;

    final l = AppLocalizations.of(context);
    final catalog = ref.read(catalogProvider).value;
    final names = [
      for (final (key, _) in found)
        catalog?.byKey(key)?.name(context.lang) ?? '???',
    ];
    final caught = found.every((f) => f.$2 == DexLevel.caught);
    final title = caught ? l.notifyCaughtTitle : l.notifySeenTitle;
    final body = names.join(', ');

    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle == AppLifecycleState.resumed) {
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text('$title $body')));
    } else {
      DiscoveryNotifications.show(title, body);
    }
  }

  /// Keeps artwork and cries of discovered Pokémon available offline.
  void _prefetch(Map<String, DexEntry>? before, Map<String, DexEntry>? after) {
    if (after == null || !ref.read(mediaPrefetchEnabledProvider)) return;
    final catalog = ref.read(catalogProvider).value;
    if (catalog == null) return;
    final added = [
      for (final key in after.keys)
        if (before == null || !before.containsKey(key)) ?catalog.byKey(key),
    ];
    if (added.isNotEmpty) prefetchSpecies(added);
  }

  void _onCryBroadcast(
    AsyncValue<CryBroadcast?>? prev,
    AsyncValue<CryBroadcast?> next,
  ) {
    final broadcast = next.value;
    if (!shouldPlayBroadcast(
      prev?.value,
      broadcast,
      initialLoad: !(prev?.hasValue ?? false),
      isDm: ref.read(isDmProvider),
    )) {
      return;
    }
    final l = AppLocalizations.of(context);
    final cry = broadcast!;
    final species = ref.read(catalogProvider).value?.byKey(cry.speciesKey);
    final source = species == null
        ? null
        : CrySource.of(species, legacy: cry.legacy) ?? CrySource.of(species);
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      if (source != null) {
        ref.read(cryPlayerProvider).play(source).catchError((Object _) {});
      }
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(l.heardCry)));
    } else {
      DiscoveryNotifications.show(l.heardCry, l.heardCryBody);
    }
  }

  void _onCampaignError(Object error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      _onRemoved();
    }
  }

  void _onRemoved() {
    if (ref.read(currentCampaignIdProvider) == null) return;
    ref.read(currentCampaignIdProvider.notifier).set(null);
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(l.removedFromCampaign)));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(dexEntriesProvider, _onDexChanged);
    ref.listen(cryBroadcastProvider, _onCryBroadcast);
    ref.listen(catalogProvider, (prev, next) {
      if (!(prev?.hasValue ?? false) && next.hasValue) {
        _prefetch(null, ref.read(dexEntriesProvider).value);
      }
    });
    ref.listen(campaignProvider, (_, next) {
      if (next.hasError) _onCampaignError(next.error!);
    });
    ref.listen(membershipProvider, (_, next) {
      if (next.value == false) _onRemoved();
    });
    return widget.child;
  }
}
