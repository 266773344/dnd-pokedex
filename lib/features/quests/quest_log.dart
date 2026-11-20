import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/quest.dart';
import '../../data/repositories/quest_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../admin/audience_picker.dart';

String questKindLabel(AppLocalizations l, QuestKind k) => switch (k) {
  QuestKind.quest => l.questKindQuest,
  QuestKind.rumor => l.questKindRumor,
};

String questStatusLabel(AppLocalizations l, QuestStatus s) => switch (s) {
  QuestStatus.open => l.questOpen,
  QuestStatus.done => l.questDone,
  QuestStatus.failed => l.questFailed,
};

IconData questIcon(Quest q) => switch ((q.kind, q.status)) {
  (_, QuestStatus.done) => Icons.check_circle_outline,
  (_, QuestStatus.failed) => Icons.cancel_outlined,
  (QuestKind.quest, _) => Icons.flag_outlined,
  (QuestKind.rumor, _) => Icons.record_voice_over_outlined,
};

/// Open quests, then rumours, then everything that's finished.
class QuestList extends ConsumerWidget {
  const QuestList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final isDm = ref.watch(isDmProvider);
    final text = Theme.of(context).textTheme;

    Widget heading(String title) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Text(title, style: text.titleSmall),
    );

    return switch (ref.watch(questsProvider)) {
      AsyncError(:final error) => Center(child: Text(l.errorGeneric('$error'))),
      AsyncData(value: final list) when list.isEmpty => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            isDm ? l.questsEmptyDm : l.questsEmpty,
            textAlign: TextAlign.center,
          ),
        ),
      ),
      AsyncData(value: final list) => () {
        final quests = [
          for (final q in list)
            if (q.isOpen && q.kind == QuestKind.quest) q,
        ];
        final rumors = [
          for (final q in list)
            if (q.isOpen && q.kind == QuestKind.rumor) q,
        ];
        final finished = [
          for (final q in list)
            if (!q.isOpen) q,
        ];
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
              children: [
                if (quests.isNotEmpty) ...[
                  heading(l.questsOpen),
                  for (final q in quests) _QuestCard(quest: q, isDm: isDm),
                ],
                if (rumors.isNotEmpty) ...[
                  heading(l.questsRumors),
                  for (final q in rumors) _QuestCard(quest: q, isDm: isDm),
                ],
                if (finished.isNotEmpty)
                  ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                    shape: const Border(),
                    title: Text(
                      l.questsFinished(finished.length),
                      style: text.titleSmall,
                    ),
                    children: [
                      for (final q in finished)
                        _QuestCard(quest: q, isDm: isDm),
                    ],
                  ),
              ],
            ),
          ),
        );
      }(),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _QuestCard extends ConsumerWidget {
  const _QuestCard({required this.quest, required this.isDm});

  final Quest quest;
  final bool isDm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final q = quest;
    final finished = !q.isOpen;

    return Card.outlined(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isDm ? () => showQuestEditor(context, q) : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    questIcon(q),
                    size: 20,
                    color: q.status == QuestStatus.failed ? scheme.error : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      q.title,
                      style: text.titleMedium?.copyWith(
                        decoration: finished
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                  if (finished)
                    Text(
                      questStatusLabel(l, q.status),
                      style: text.labelMedium,
                    ),
                ],
              ),
              if (q.place.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.place_outlined, size: 16),
                    const SizedBox(width: 4),
                    Expanded(child: Text(q.place, style: text.labelMedium)),
                  ],
                ),
              ],
              if (q.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(q.description),
              ],
              if (isDm && !Audience.isEveryone(q.audience)) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      q.audience.isEmpty
                          ? Icons.visibility_off_outlined
                          : Icons.person_outline,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        q.audience.isEmpty
                            ? l.questDraft
                            : audienceLabel(
                                l,
                                q.audience,
                                ref.watch(playersProvider),
                              ),
                        style: text.labelMedium,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// DM-only: write a new quest ([quest.id] empty) or edit one.
Future<void> showQuestEditor(BuildContext context, Quest quest) =>
    showDialog<void>(
      context: context,
      builder: (context) => _QuestEditor(initial: quest),
    );

class _QuestEditor extends ConsumerStatefulWidget {
  const _QuestEditor({required this.initial});

  final Quest initial;

  @override
  ConsumerState<_QuestEditor> createState() => _QuestEditorState();
}

class _QuestEditorState extends ConsumerState<_QuestEditor> {
  late final _title = TextEditingController(text: widget.initial.title);
  late final _place = TextEditingController(text: widget.initial.place);
  late final _description = TextEditingController(
    text: widget.initial.description,
  );
  late var _kind = widget.initial.kind;
  late var _status = widget.initial.status;
  late var _audience = widget.initial.audience;
  var _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _place.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(String cid) action) async {
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null) return;
    setState(() => _saving = true);
    try {
      await action(cid);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).saveFailed('$e')),
          ),
        );
      }
    }
  }

  Future<void> _save() => _run(
    (cid) => ref
        .read(questRepositoryProvider)
        .saveQuest(
          cid,
          widget.initial.copyWith(
            title: _title.text,
            kind: _kind,
            status: _status,
            place: _place.text,
            description: _description.text,
            audience: _audience,
          ),
        ),
  );

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.questDeleteTitle(widget.initial.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      await _run(
        (cid) => ref
            .read(questRepositoryProvider)
            .deleteQuest(cid, widget.initial.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isNew = widget.initial.id.isEmpty;
    return AlertDialog(
      title: Text(isNew ? l.questNew : l.questEdit),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<QuestKind>(
                segments: [
                  for (final k in QuestKind.values)
                    ButtonSegment(
                      value: k,
                      label: Text(questKindLabel(l, k)),
                      icon: Icon(questIcon(Quest(id: '', title: '', kind: k))),
                    ),
                ],
                selected: {_kind},
                onSelectionChanged: (s) => setState(() => _kind = s.single),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _title,
                autofocus: isNew,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l.questTitle),
                onChanged: (_) => setState(() {}),
              ),
              TextField(
                controller: _place,
                maxLength: 60,
                decoration: InputDecoration(
                  labelText: l.place,
                  hintText: l.placeHint,
                ),
              ),
              TextField(
                controller: _description,
                minLines: 2,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l.description),
              ),
              if (!isNew) ...[
                const SizedBox(height: 16),
                SegmentedButton<QuestStatus>(
                  segments: [
                    for (final s in QuestStatus.values)
                      ButtonSegment(
                        value: s,
                        label: Text(questStatusLabel(l, s)),
                      ),
                  ],
                  selected: {_status},
                  onSelectionChanged: (s) => setState(() => _status = s.single),
                ),
              ],
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: AudienceChip(
                  audience: _audience,
                  allowNobody: true,
                  onChanged: (a) => setState(() => _audience = a),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (!isNew)
          TextButton(
            onPressed: _saving ? null : _delete,
            child: Text(l.delete),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: _saving || _title.text.trim().isEmpty ? null : _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}
