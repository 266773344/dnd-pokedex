import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dialogs.dart';
import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/party.dart';
import '../../data/repositories/party_repository.dart';
import '../../data/repositories/srd_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../dex/widgets/species_artwork.dart';
import '../dex/widgets/type_chip.dart';
import '../srd/item_tile.dart';
import '../srd/items_screen.dart';
import '../srd/move_tile.dart';
import '../srd/moves_screen.dart';
import '../srd/stat_block_section.dart';
import 'hp_row.dart';
import 'party_common.dart';

/// One trained Pokémon: level, held item, moves and values. Changes are
/// saved right away.
class PartyPokemonScreen extends ConsumerWidget {
  const PartyPokemonScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final party = ref.watch(partyPokemonProvider);
    final pokemon = party.value?.where((p) => p.id == id).firstOrNull;
    final srd = ref.watch(srdProvider).value;
    final cid = ref.watch(currentCampaignIdProvider);
    if (pokemon == null || srd == null || cid == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: party.hasError
              ? Text(l.teamLoadFailed('${party.error}'))
              : party.hasValue && srd != null
              ? Text(l.pokemonGone)
              : const CircularProgressIndicator(),
        ),
      );
    }

    final lang = context.lang;
    final text = Theme.of(context).textTheme;
    final canEdit = ref.watch(canEditTrainerProvider(pokemon.ownerUid));
    final repo = ref.watch(partyRepositoryProvider);
    final vis = ref.visibilityOf(pokemon);
    final species = ref.speciesOf(pokemon);
    final block = species == null
        ? null
        : srd.statBlock(species, pokemon.formId);
    final types = block?.types ?? species?.types ?? const <String>[];
    final name = ref.displayName(pokemon, lang);
    final held = srd.item(pokemon.heldItem);
    final players = ref.watch(playersProvider);

    Future<void> update(Map<String, Object?> fields) =>
        runSaving(context, () => repo.update(cid, pokemon, fields));

    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: [
          if (canEdit)
            IconButton(
              tooltip: l.nickname,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final value = await promptText(
                  context,
                  label: l.nickname,
                  initial: pokemon.nickname,
                  allowEmpty: true,
                );
                if (value != null && context.mounted) {
                  await update({'nickname': value});
                }
              },
            ),
          if (canEdit)
            IconButton(
              tooltip: l.release,
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final router = GoRouter.of(context);
                final ok = await confirmAction(
                  context,
                  l.releaseConfirm(name),
                  action: l.release,
                );
                if (!ok || !context.mounted) return;
                if (await runSaving(context, () => repo.release(cid, id))) {
                  router.go('/team');
                }
              },
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: SizedBox.square(
                  dimension: 200,
                  child: species == null
                      ? const Icon(Icons.catching_pokemon, size: 96)
                      : SpeciesArtwork(
                          species,
                          size: 200,
                          shiny: pokemon.shiny,
                          silhouette: !vis.shows(RevealField.artwork),
                          form: pokemon.formId == null ? null : block,
                          heroTag: 'party-$id',
                        ),
                ),
              ),
              Text(
                '${ref.speciesName(pokemon, lang)} · '
                '${ref.trainerName(context, pokemon.ownerUid)}',
                style: text.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                children: [for (final t in types) TypeChip(t)],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (canEdit)
                    IconButton.outlined(
                      tooltip: l.less,
                      onPressed: pokemon.level > 1
                          ? () => update({'level': pokemon.level - 1})
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      l.levelLabel(pokemon.level),
                      style: text.titleLarge,
                    ),
                  ),
                  if (canEdit)
                    IconButton.outlined(
                      tooltip: l.more,
                      onPressed: pokemon.level < PartyPokemon.maxLevel
                          ? () => update({'level': pokemon.level + 1})
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                ],
              ),
              if (canEdit || pokemon.hp != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: HpRow(
                    pokemon,
                    onEditMax: canEdit
                        ? () async {
                            final value = await promptText(
                              context,
                              label: l.maxHp,
                              initial: '${pokemon.maxHp ?? ''}',
                              maxLength: 4,
                              allowEmpty: true,
                              digitsOnly: true,
                            );
                            if (value == null || !context.mounted) return;
                            await update(
                              pokemon.maxHpFields(int.tryParse(value)),
                            );
                          }
                        : null,
                  ),
                ),
              if (canEdit && (species?.hasShiny ?? false))
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.auto_awesome),
                  title: Text(l.shiny),
                  value: pokemon.shiny,
                  onChanged: (on) => update({'shiny': on}),
                ),
              if (species != null && block != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: FormField5e(
                    forms: srd.formsOf(species),
                    value: block.id,
                    onChanged: canEdit
                        ? (formId) => update({
                            'formId': formId == srd.statBlock(species)?.id
                                ? null
                                : formId,
                          })
                        : null,
                  ),
                ),
              if (ref.watch(isDmProvider) && players.isNotEmpty)
                InputDecorator(
                  decoration: InputDecoration(
                    labelText: l.owner,
                    border: const OutlineInputBorder(),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isDense: true,
                      isExpanded: true,
                      value: players.any((m) => m.uid == pokemon.ownerUid)
                          ? pokemon.ownerUid
                          : null,
                      onChanged: (uid) => update({'ownerUid': uid}),
                      items: [
                        for (final m in players)
                          DropdownMenuItem(
                            value: m.uid,
                            child: Text(m.displayName),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Text(l.heldItem, style: text.titleMedium),
              Card.outlined(
                clipBehavior: Clip.antiAlias,
                child: held == null
                    ? ListTile(
                        leading: const Icon(Icons.backpack_outlined),
                        title: Text(l.noHeldItem),
                        trailing: canEdit ? const Icon(Icons.add) : null,
                        onTap: canEdit
                            ? () async {
                                final item = await pickItem(context);
                                if (item != null && context.mounted) {
                                  await update({'heldItem': item.id});
                                }
                              }
                            : null,
                      )
                    : ItemTile(
                        held,
                        key: ValueKey(held.id),
                        trailing: canEdit
                            ? IconButton(
                                tooltip: l.removeItem,
                                onPressed: () => update({'heldItem': null}),
                                icon: const Icon(Icons.close),
                              )
                            : null,
                      ),
              ),
              const SizedBox(height: 16),
              Text(l.knownMoves(pokemon.moves.length), style: text.titleMedium),
              Card.outlined(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (pokemon.moves.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(l.noMoves),
                      ),
                    for (final moveId in pokemon.moves)
                      if (srd.move(moveId) case final move?)
                        MoveTile(
                          move,
                          key: ValueKey(moveId),
                          level: pokemon.level,
                          trailing: canEdit
                              ? IconButton(
                                  tooltip: l.removeMove,
                                  onPressed: () => runSaving(
                                    context,
                                    () => repo.removeMove(cid, pokemon, moveId),
                                  ),
                                  icon: const Icon(Icons.close),
                                )
                              : null,
                        ),
                    if (pokemon.moves.length > PartyPokemon.usualMoves)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(l.manyMovesHint, style: text.bodySmall),
                      ),
                    if (canEdit)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: FilledButton.tonalIcon(
                          onPressed: () async {
                            final move = await pickMove(
                              context,
                              learner: block,
                              level: pokemon.level,
                              known: {...pokemon.moves},
                            );
                            if (move != null && context.mounted) {
                              await runSaving(
                                context,
                                () => repo.addMove(cid, pokemon, move.id),
                              );
                            }
                          },
                          icon: const Icon(Icons.add),
                          label: Text(l.addMove),
                        ),
                      ),
                  ],
                ),
              ),
              if (canEdit || pokemon.notes.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(l.dmNotes, style: text.titleMedium),
                Card.outlined(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(Icons.notes),
                    title: Text(pokemon.notes.isEmpty ? '–' : pokemon.notes),
                    trailing: canEdit ? const Icon(Icons.edit_outlined) : null,
                    onTap: canEdit
                        ? () async {
                            final value = await promptText(
                              context,
                              label: l.dmNotes,
                              initial: pokemon.notes,
                              maxLength: null,
                              allowEmpty: true,
                              multiline: true,
                            );
                            if (value != null && context.mounted) {
                              await update({'notes': value});
                            }
                          }
                        : null,
                  ),
                ),
              ],
              if (block != null &&
                  (canEdit || vis.shows(RevealField.stats))) ...[
                const SizedBox(height: 16),
                StatBlockCard(block: block, srd: srd),
                LearnsetCard(block: block, srd: srd),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
