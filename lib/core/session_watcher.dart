import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models/campaign.dart';
import '../data/models/dex_entry.dart';
import '../data/models/quest.dart';
import '../data/repositories/campaign_repository.dart';
import '../data/repositories/dex_repository.dart';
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

/// Members left behind by an earlier DM device: they joined as the DM (no
/// join code) but aren't the DM any more, e.g. after a recovery.
List<Member> formerDmMembers(List<Member> members, String dmUid) => [
  for (final m in members)
    if (m.uid != dmUid && m.joinCode == null) m,
];

/// Wraps the signed-in part of the app:
/// - tells players about newly revealed Pokémon (snackbar in foreground,
///   system notification in background),
/// - tells players about new and finished quests,
/// - removes the DM's old devices from the party after a recovery,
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

  void _onQuestsChanged(
    AsyncValue<List<Quest>>? prev,
    AsyncValue<List<Quest>> next,
  ) {
    final before = prev?.value;
    final after = next.value;
    if (before == null || after == null || ref.read(isDmProvider)) return;
    final news = questNews(before, after);
    if (news.isEmpty) return;
    final l = AppLocalizations.of(context);
    final lines = [
      for (final (q, what) in news)
        switch (what) {
          QuestNews.added when q.kind == QuestKind.rumor => l.notifyNewRumor(
            q.title,
          ),
          QuestNews.added => l.notifyNewQuest(q.title),
          QuestNews.done => l.notifyQuestDone(q.title),
          QuestNews.failed => l.notifyQuestFailed(q.title),
        },
    ];
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(lines.join('\n'))));
    } else {
      DiscoveryNotifications.show(l.notifyQuestTitle, lines.join('\n'));
    }
  }

  final _removing = <String>{};

  void _removeFormerDm() {
    final cid = ref.read(currentCampaignIdProvider);
    final campaign = ref.read(campaignProvider).value;
    final members = ref.read(membersProvider).value;
    if (cid == null || campaign == null || members == null) return;
    if (!ref.read(isDmProvider)) return;
    final repo = ref.read(campaignRepositoryProvider);
    for (final m in formerDmMembers(members, campaign.dmUid)) {
      if (!_removing.add(m.uid)) continue;
      repo.removeMember(cid, m.uid).catchError((Object _) {
        _removing.remove(m.uid);
      });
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
    ref.listen(dexCatalogProvider, (prev, next) {
      if (!(prev?.hasValue ?? false) && next.hasValue) {
        _prefetch(null, ref.read(dexEntriesProvider).value);
      }
    });
    ref.listen(questsProvider, _onQuestsChanged);
    ref.listen(membersProvider, (_, _) => _removeFormerDm());
    ref.listen(campaignProvider, (_, next) {
      if (next.hasError) _onCampaignError(next.error!);
      _removeFormerDm();
    });
    ref.listen(membershipProvider, (_, next) {
      if (next.value == false) _onRemoved();
    });
    return widget.child;
  }
}
