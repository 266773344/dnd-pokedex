import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../data/models/party.dart';
import '../../data/models/quest.dart';
import '../../l10n/gen/app_localizations.dart';
import '../quests/quest_log.dart';
import 'encounter_log_screen.dart';

/// The "Logbuch" tab: encounters and the quest log side by side.
class LogScreen extends ConsumerStatefulWidget {
  const LogScreen({super.key});

  @override
  ConsumerState<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends ConsumerState<LogScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this)
    ..addListener(_onTab);

  /// The button changes with the tab.
  void _onTab() {
    if (!_tabs.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isDm = ref.watch(isDmProvider);
    final quests = _tabs.index == 1;
    final open = [
      for (final q in ref.watch(questsProvider).value ?? const <Quest>[])
        if (q.isOpen) q,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l.navLog),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: l.logEncounters),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.logQuests),
                  if (open.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Badge.count(count: open.length),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: !isDm
          ? null
          : quests
          ? FloatingActionButton.extended(
              key: const ValueKey('add-quest'),
              onPressed: () =>
                  showQuestEditor(context, const Quest(id: '', title: '')),
              icon: const Icon(Icons.add),
              label: Text(l.questAdd),
            )
          : FloatingActionButton.extended(
              key: const ValueKey('add-encounter'),
              onPressed: () => showEncounterEditor(
                context,
                Encounter(id: '', at: DateTime.now()),
              ),
              icon: const Icon(Icons.add),
              label: Text(l.addEncounter),
            ),
      body: TabBarView(
        controller: _tabs,
        children: const [EncounterList(), QuestList()],
      ),
    );
  }
}
