import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models/dex_entry.dart';
import '../data/repositories/dex_repository.dart';
import '../data/repositories/region_repository.dart';
import '../l10n/gen/app_localizations.dart';
import 'firebase/firebase_setup.dart';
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
    _backfillAudience(after);
    // Skip the initial load and the DM's own changes.
    if (before == null || after == null || ref.read(isDmProvider)) return;
    final found = dexDiscoveries(before, after);
    if (found.isEmpty) return;

    final l = AppLocalizations.of(context);
    final catalog = ref.read(dexCatalogProvider).value;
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
    final catalog = ref.read(dexCatalogProvider).value;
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
      uid: ref.read(authUidProvider).value,
    )) {
      return;
    }
    final l = AppLocalizations.of(context);
    final source = broadcast!.source;
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      ref.read(cryPlayerProvider).play(source).catchError((Object _) {});
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(l.heardCry)));
    } else {
      DiscoveryNotifications.show(l.heardCry, l.heardCryBody);
    }
  }

  var _backfilling = false;

  /// Entries from before split parties need an audience so players' queries
  /// find them; only the DM may write it.
  void _backfillAudience(Map<String, DexEntry>? entries) {
    final cid = ref.read(currentCampaignIdProvider);
    if (_backfilling || entries == null || cid == null) return;
    if (!ref.read(isDmProvider)) return;
    final missing = [
      for (final e in entries.values)
        if (e.audienceMissing) e.key,
    ];
    if (missing.isEmpty) return;
    _backfilling = true;
    ref
        .read(dexRepositoryProvider)
        .backfillAudience(cid, missing)
        .catchError((Object _) {})
        .whenComplete(() => _backfilling = false);
  }

  var _syncingLayout = false;

  /// Keeps the shared layout (what players' land is drawn from) in step
  /// with the DM's map.
  void _syncLayout() {
    final cid = ref.read(currentCampaignIdProvider);
    if (_syncingLayout || cid == null || !ref.read(isDmProvider)) return;
    final map = ref.read(regionMapProvider).value;
    final stored = ref.read(regionLayoutDocProvider);
    if (map == null || !stored.hasValue) return;
    if (stored.value == map.layout) return;
    if (stored.value == null && map.layout.isEmpty) return;
    _syncingLayout = true;
    ref
        .read(regionRepositoryProvider)
        .saveLayout(cid, map.layout)
        .catchError((Object _) {})
        .whenComplete(() => _syncingLayout = false);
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
    ref.listen(dexCatalogProvider, (prev, next) {
      if (!(prev?.hasValue ?? false) && next.hasValue) {
        _prefetch(null, ref.read(dexEntriesProvider).value);
      }
    });
    ref.listen(regionMapProvider, (_, _) => _syncLayout());
    ref.listen(regionLayoutDocProvider, (_, _) => _syncLayout());
    ref.listen(campaignProvider, (_, next) {
      if (next.hasError) _onCampaignError(next.error!);
    });
    ref.listen(membershipProvider, (_, next) {
      if (next.value == false) _onRemoved();
    });
    return widget.child;
  }
}
