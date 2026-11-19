import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/party.dart';
import '../../data/models/region.dart';
import '../../data/repositories/dex_repository.dart';
import '../../data/repositories/party_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../admin/audience_picker.dart';
import 'species_picker.dart';

String outcomeLabel(AppLocalizations l, EncounterOutcome o) => switch (o) {
  EncounterOutcome.seen => l.outcomeSeen,
  EncounterOutcome.fought => l.outcomeFought,
  EncounterOutcome.caught => l.outcomeCaught,
  EncounterOutcome.fled => l.outcomeFled,
  EncounterOutcome.befriended => l.outcomeBefriended,
};

IconData outcomeIcon(EncounterOutcome o) => switch (o) {
  EncounterOutcome.seen => Icons.visibility_outlined,
  EncounterOutcome.fought => Icons.sports_martial_arts,
  EncounterOutcome.caught => Icons.catching_pokemon,
  EncounterOutcome.fled => Icons.directions_run,
  EncounterOutcome.befriended => Icons.favorite_outline,
};

/// The session log: what the party met, where and how it ended.
class EncounterLogScreen extends ConsumerWidget {
  const EncounterLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final isDm = ref.watch(isDmProvider);
    final log = ref.watch(encountersProvider);
    final day = DateFormat.yMMMMEEEEd(context.lang);

    return Scaffold(
      appBar: AppBar(title: Text(l.navLog)),
      floatingActionButton: isDm
          ? FloatingActionButton.extended(
              onPressed: () => showEncounterEditor(
                context,
                Encounter(id: '', at: DateTime.now()),
              ),
              icon: const Icon(Icons.add),
              label: Text(l.addEncounter),
            )
          : null,
      body: switch (log) {
        AsyncError(:final error) => Center(
          child: Text(l.errorGeneric('$error')),
        ),
        AsyncData(value: final list) when list.isEmpty => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              isDm ? l.logEmptyDm : l.logEmpty,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        AsyncData(value: final list) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final e = list[i];
                final newDay =
                    i == 0 || !DateUtils.isSameDay(list[i - 1].at, e.at);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (newDay)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                        child: Text(
                          day.format(e.at),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    _EncounterCard(encounter: e, isDm: isDm),
                  ],
                );
              },
            ),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _EncounterCard extends ConsumerWidget {
  const _EncounterCard({required this.encounter, required this.isDm});

  final Encounter encounter;
  final bool isDm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final e = encounter;

    return Card.outlined(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isDm ? () => showEncounterEditor(context, e) : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(outcomeIcon(e.outcome), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      e.place.isEmpty ? outcomeLabel(l, e.outcome) : e.place,
                      style: text.titleMedium,
                    ),
                  ),
                  if (e.place.isNotEmpty)
                    Text(outcomeLabel(l, e.outcome), style: text.labelMedium),
                ],
              ),
              if (e.speciesKeys.isNotEmpty) ...[
                const SizedBox(height: 8),
                SpeciesChips(e.speciesKeys),
              ],
              if (e.notes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(e.notes),
              ],
              if (isDm && !Audience.isEveryone(e.audience)) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.person_outline, size: 16),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        audienceLabel(
                          l,
                          e.audience,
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

/// DM-only: log a new encounter ([e.id] empty) or edit one.
Future<void> showEncounterEditor(BuildContext context, Encounter e) =>
    showDialog<void>(
      context: context,
      builder: (context) => _EncounterEditor(initial: e),
    );

class _EncounterEditor extends ConsumerStatefulWidget {
  const _EncounterEditor({required this.initial});

  final Encounter initial;

  @override
  ConsumerState<_EncounterEditor> createState() => _EncounterEditorState();
}

class _EncounterEditorState extends ConsumerState<_EncounterEditor> {
  late var _at = widget.initial.at;
  late final _place = TextEditingController(text: widget.initial.place);
  final _placeFocus = FocusNode();
  late final _notes = TextEditingController(text: widget.initial.notes);
  late var _species = [...widget.initial.speciesKeys];
  late var _outcome = widget.initial.outcome;
  late var _audience = widget.initial.audience;

  /// Reveal newly met Pokémon in the dex (as "seen", same audience).
  late var _reveal = widget.initial.id.isEmpty;
  var _saving = false;

  @override
  void dispose() {
    _place.dispose();
    _placeFocus.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(partyRepositoryProvider)
          .saveEncounter(
            cid,
            Encounter(
              id: widget.initial.id,
              at: _at,
              place: _place.text,
              speciesKeys: _species,
              outcome: _outcome,
              notes: _notes.text,
              audience: _audience,
            ),
          );
      if (_reveal) {
        final entries = ref.read(dexEntriesProvider).value ?? const {};
        final dex = ref.read(dexRepositoryProvider);
        final level = _outcome == EncounterOutcome.caught
            ? DexLevel.caught
            : DexLevel.seen;
        for (final key in _species) {
          final current = entries[key];
          if (current == null) {
            await dex.setLevel(cid, key, level, audience: _audience);
          } else if (level == DexLevel.caught &&
              current.level == DexLevel.seen) {
            await dex.setLevel(cid, key, level, current: current);
          }
        }
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.saveFailed('$e'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final catalog = ref.watch(dexCatalogProvider).value;
    final isNew = widget.initial.id.isEmpty;

    return AlertDialog(
      title: Text(isNew ? l.addEncounter : l.editEncounter),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: Text(DateFormat.yMMMMd(lang).format(_at)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _at,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => _at = picked);
                },
              ),
              RawAutocomplete<String>(
                textEditingController: _place,
                focusNode: _placeFocus,
                optionsBuilder: (value) {
                  final q = value.text.trim().toLowerCase();
                  if (q.isEmpty) return const [];
                  final map = ref.read(regionMapProvider).value;
                  return {
                    for (final p in map?.places ?? const <MapPlace>[]) p.name,
                    for (final r in map?.routes ?? const <MapRoute>[])
                      if (r.name.isNotEmpty) r.name,
                  }.where(
                    (n) => n.toLowerCase().contains(q) && n.toLowerCase() != q,
                  );
                },
                fieldViewBuilder: (context, controller, focus, onSubmit) =>
                    TextField(
                      controller: controller,
                      focusNode: focus,
                      decoration: InputDecoration(
                        labelText: l.place,
                        hintText: l.placeHint,
                      ),
                      maxLength: 60,
                      onSubmitted: (_) => onSubmit(),
                    ),
                optionsViewBuilder: (context, onSelected, options) => Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxHeight: 200,
                        maxWidth: 400,
                      ),
                      child: ListView(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        children: [
                          for (final o in options)
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.place_outlined),
                              title: Text(o),
                              onTap: () => onSelected(o),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final key in _species)
                    InputChip(
                      label: Text(catalog?.byKey(key)?.name(lang) ?? key),
                      onDeleted: () => setState(() => _species.remove(key)),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add),
                    label: Text(l.pickSpeciesMulti),
                    onPressed: () async {
                      final picked = await showSpeciesPicker(
                        context,
                        species: catalog?.species ?? const [],
                        selected: _species,
                        multi: true,
                      );
                      if (picked != null) setState(() => _species = picked);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<EncounterOutcome>(
                isExpanded: true,
                initialValue: _outcome,
                decoration: InputDecoration(labelText: l.outcome),
                items: [
                  for (final o in EncounterOutcome.values)
                    DropdownMenuItem(
                      value: o,
                      child: Row(
                        children: [
                          Icon(outcomeIcon(o), size: 18),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              outcomeLabel(l, o),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                onChanged: (o) => setState(() => _outcome = o ?? _outcome),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notes,
                decoration: InputDecoration(labelText: l.dmNotes),
                minLines: 1,
                maxLines: 5,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: AudienceChip(
                  audience: _audience,
                  onChanged: (a) => setState(() => _audience = a),
                ),
              ),
              if (_species.isNotEmpty)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _reveal,
                  title: Text(l.revealFromEncounter),
                  onChanged: (v) => setState(() => _reveal = v ?? true),
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (!isNew)
          TextButton(
            onPressed: _saving
                ? null
                : () async {
                    final cid = ref.read(currentCampaignIdProvider);
                    if (cid == null) return;
                    await ref
                        .read(partyRepositoryProvider)
                        .deleteEncounter(cid, widget.initial.id);
                    if (context.mounted) Navigator.pop(context);
                  },
            child: Text(l.delete),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _saving ? null : _save, child: Text(l.save)),
      ],
    );
  }
}

/// Chips for the Pokémon in an encounter; ones the viewer doesn't know yet
/// show as "???". Tapping a known one opens it in the Pokédex.
class SpeciesChips extends ConsumerWidget {
  const SpeciesChips(this.keys, {super.key});

  final List<String> keys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDm = ref.watch(isDmProvider);
    final catalog = ref.watch(dexCatalogProvider).value;
    final entries = ref.watch(dexEntriesProvider).value ?? const {};
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final key in keys)
          if (catalog?.byKey(key) case final s?
              when isDm || entries.containsKey(key))
            ActionChip(
              label: Text(s.name(context.lang)),
              onPressed: () => context.go('/dex/$key'),
            )
          else
            const Chip(label: Text('???')),
      ],
    );
  }
}
