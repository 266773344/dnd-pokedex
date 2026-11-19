import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/firebase/firebase_setup.dart';
import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/campaign.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/party.dart';
import '../../data/models/species.dart';
import '../../data/repositories/party_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../dex/widgets/species_artwork.dart';
import '../dex/widgets/type_chip.dart';
import 'species_picker.dart';

/// Everyone's Pokémon, grouped by player (own team first).
class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final uid = ref.watch(authUidProvider).value;
    final isDm = ref.watch(isDmProvider);
    final team = ref.watch(teamProvider);
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final dmUid = ref.watch(campaignProvider).value?.dmUid;

    final owners = <String>{
      ?uid,
      for (final m in members)
        if (m.uid != dmUid) m.uid,
      for (final mon in team.value ?? const <TeamMon>[]) mon.ownerUid,
    }.toList();
    if (isDm) owners.remove(uid); // The DM usually has no team of their own.
    String name(String owner) => owner == uid
        ? l.yourTeam
        : members.where((m) => m.uid == owner).firstOrNull?.displayName ??
              l.formerMember;

    return Scaffold(
      appBar: AppBar(title: Text(l.navTeam)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTeamMonEditor(
          context,
          ref,
          TeamMon(
            id: '',
            ownerUid: isDm && owners.isNotEmpty ? owners.first : uid ?? '',
            speciesKey: '',
          ),
        ),
        icon: const Icon(Icons.add),
        label: Text(l.addTeamMon),
      ),
      body: switch (team) {
        AsyncError(:final error) => Center(
          child: Text(l.errorGeneric('$error')),
        ),
        AsyncData(value: final mons) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
              children: [
                if (owners.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(l.noPlayersYet, textAlign: TextAlign.center),
                  ),
                for (final owner in owners) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                    child: Text(
                      name(owner),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (!mons.any((m) => m.ownerUid == owner))
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        l.teamEmpty,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  for (final mon in mons)
                    if (mon.ownerUid == owner)
                      TeamMonCard(
                        mon: mon,
                        editable: isDm || mon.ownerUid == uid,
                      ),
                ],
              ],
            ),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class TeamMonCard extends ConsumerWidget {
  const TeamMonCard({super.key, required this.mon, required this.editable});

  final TeamMon mon;
  final bool editable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final species = ref.watch(dexCatalogProvider).value?.byKey(mon.speciesKey);
    final vis = DexVisibility(
      entry: ref.watch(dexEntriesProvider).value?[mon.speciesKey],
      isDm: ref.watch(isDmProvider),
    );
    final speciesName = species != null && vis.listed
        ? species.name(context.lang)
        : '???';
    final hp = mon.hp;
    final maxHp = mon.maxHp;
    final cid = ref.read(currentCampaignIdProvider);

    void changeHp(int delta) {
      if (cid == null || hp == null) return;
      final next = mon.withHp(hp + delta).hp!;
      ref.read(partyRepositoryProvider).setTeamMonHp(cid, mon.id, next);
    }

    return Card.filled(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: editable
            ? () => showTeamMonEditor(context, ref, mon)
            : species != null && vis.listed
            ? () => context.go('/dex/${species.key}')
            : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox.square(
                dimension: 72,
                child: species == null
                    ? const Icon(Icons.help_outline)
                    : SpeciesArtwork(
                        species,
                        size: 72,
                        hero: false,
                        silhouette: !vis.shows(RevealField.artwork),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mon.nickname.isEmpty ? speciesName : mon.nickname,
                      style: text.titleMedium,
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (mon.nickname.isNotEmpty)
                          Text(speciesName, style: text.bodySmall),
                        if (mon.level != null)
                          Text(
                            l.levelShort(mon.level!),
                            style: text.labelLarge,
                          ),
                        if (species != null && vis.listed)
                          for (final t in species.types)
                            TypeChip(t, dense: true),
                      ],
                    ),
                    if (hp != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              maxHp == null
                                  ? '${l.dndHp} $hp'
                                  : '${l.dndHp} $hp / $maxHp',
                              style: text.labelLarge,
                            ),
                          ),
                          if (editable) ...[
                            IconButton.outlined(
                              visualDensity: VisualDensity.compact,
                              tooltip: l.hpMinus,
                              onPressed: hp > 0 ? () => changeHp(-1) : null,
                              icon: const Icon(Icons.remove),
                            ),
                            IconButton.outlined(
                              visualDensity: VisualDensity.compact,
                              tooltip: l.hpPlus,
                              onPressed: maxHp == null || hp < maxHp
                                  ? () => changeHp(1)
                                  : null,
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ],
                      ),
                      if (maxHp != null && maxHp > 0)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (hp / maxHp).clamp(0, 1),
                            minHeight: 8,
                            color: hp / maxHp > 0.5
                                ? Colors.green
                                : hp / maxHp > 0.2
                                ? Colors.orange
                                : scheme.error,
                            backgroundColor: scheme.surfaceContainerHighest,
                          ),
                        ),
                    ],
                    if (mon.moves.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(mon.moves, style: text.bodyMedium),
                    ],
                    if (mon.notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(mon.notes, style: text.bodySmall),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Add or edit a team Pokémon ([mon.id] empty = new).
Future<void> showTeamMonEditor(
  BuildContext context,
  WidgetRef ref,
  TeamMon mon,
) => showDialog<void>(
  context: context,
  builder: (context) => _TeamMonEditor(initial: mon),
);

class _TeamMonEditor extends ConsumerStatefulWidget {
  const _TeamMonEditor({required this.initial});

  final TeamMon initial;

  @override
  ConsumerState<_TeamMonEditor> createState() => _TeamMonEditorState();
}

class _TeamMonEditorState extends ConsumerState<_TeamMonEditor> {
  late var _speciesKey = widget.initial.speciesKey;
  late var _owner = widget.initial.ownerUid;
  late final _nickname = TextEditingController(text: widget.initial.nickname);
  late final _level = TextEditingController(
    text: widget.initial.level?.toString() ?? '',
  );
  late final _hp = TextEditingController(
    text: widget.initial.hp?.toString() ?? '',
  );
  late final _maxHp = TextEditingController(
    text: widget.initial.maxHp?.toString() ?? '',
  );
  late final _moves = TextEditingController(text: widget.initial.moves);
  late final _notes = TextEditingController(text: widget.initial.notes);
  var _saving = false;

  @override
  void dispose() {
    for (final c in [_nickname, _level, _hp, _maxHp, _moves, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  /// What may be picked: anything for the DM, known Pokémon for players.
  List<Species> _choices() {
    final catalog = ref.read(dexCatalogProvider).value;
    if (catalog == null) return const [];
    if (ref.read(isDmProvider)) return catalog.species;
    final entries = ref.read(dexEntriesProvider).value ?? const {};
    return [
      for (final s in catalog.species)
        if (entries.containsKey(s.key)) s,
    ];
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null || _speciesKey.isEmpty) return;
    int? n(TextEditingController c) => int.tryParse(c.text.trim());
    final maxHp = n(_maxHp);
    final mon = TeamMon(
      id: widget.initial.id,
      ownerUid: _owner,
      speciesKey: _speciesKey,
      nickname: _nickname.text,
      level: n(_level),
      hp: n(_hp) ?? maxHp,
      maxHp: maxHp,
      moves: _moves.text,
      notes: _notes.text,
      createdAt: widget.initial.createdAt,
    );
    setState(() => _saving = true);
    try {
      await ref.read(partyRepositoryProvider).saveTeamMon(cid, mon);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.saveFailed('$e'))));
      }
    }
  }

  Future<void> _delete() async {
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null) return;
    await ref
        .read(partyRepositoryProvider)
        .deleteTeamMon(cid, widget.initial.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final isDm = ref.watch(isDmProvider);
    final species = ref.watch(dexCatalogProvider).value?.byKey(_speciesKey);
    final entries = ref.watch(dexEntriesProvider).value ?? const {};
    final players = ref.watch(playersProvider);
    final digits = [FilteringTextInputFormatter.digitsOnly];

    Widget numberField(TextEditingController c, String label) => SizedBox(
      width: 96,
      child: TextField(
        controller: c,
        decoration: InputDecoration(labelText: label),
        keyboardType: TextInputType.number,
        inputFormatters: digits,
      ),
    );

    return AlertDialog(
      title: Text(widget.initial.id.isEmpty ? l.addTeamMon : l.editTeamMon),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showSpeciesPicker(
                    context,
                    species: _choices(),
                    silhouette: (s) => !DexVisibility(
                      entry: entries[s.key],
                      isDm: isDm,
                    ).shows(RevealField.artwork),
                  );
                  if (picked != null) {
                    setState(() => _speciesKey = picked.single);
                  }
                },
                icon: const Icon(Icons.catching_pokemon),
                label: Text(species?.name(lang) ?? l.pickSpecies),
              ),
              if (isDm && players.isNotEmpty) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: players.any((p) => p.uid == _owner)
                      ? _owner
                      : null,
                  decoration: InputDecoration(labelText: l.owner),
                  items: [
                    for (final p in players)
                      DropdownMenuItem(
                        value: p.uid,
                        child: Text(p.displayName),
                      ),
                  ],
                  onChanged: (v) => setState(() => _owner = v ?? _owner),
                ),
              ],
              TextField(
                controller: _nickname,
                decoration: InputDecoration(labelText: l.nickname),
                maxLength: 40,
              ),
              Wrap(
                spacing: 12,
                children: [
                  numberField(_level, l.level),
                  numberField(_hp, l.dndHp),
                  numberField(_maxHp, l.maxHp),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _moves,
                decoration: InputDecoration(labelText: l.moves),
                maxLines: 3,
                minLines: 1,
              ),
              TextField(
                controller: _notes,
                decoration: InputDecoration(labelText: l.dmNotes),
                maxLines: 4,
                minLines: 1,
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (widget.initial.id.isNotEmpty)
          TextButton(
            onPressed: _saving ? null : _delete,
            child: Text(l.releaseTeamMon),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: _saving || _speciesKey.isEmpty || _owner.isEmpty
              ? null
              : _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}
