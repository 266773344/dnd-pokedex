import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dialogs.dart';
import '../../core/firebase/firebase_setup.dart';
import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/party.dart';
import '../../data/repositories/party_repository.dart';
import '../../data/repositories/srd_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../dex/widgets/species_artwork.dart';
import 'hp_row.dart';
import 'party_common.dart';
import 'species_picker.dart';

/// Every trainer with their Pokémon and bag, one's own first.
class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final pokemon = ref.watch(partyPokemonProvider);
    final bags = ref.watch(bagsProvider);
    final isDm = ref.watch(isDmProvider);
    final myUid = ref.watch(authUidProvider).value;
    final players = ref.watch(playersProvider);
    final memberUids = {
      for (final m in ref.watch(membersProvider).value ?? const []) m.uid,
    };

    Widget body;
    if (pokemon.error ?? bags.error case final error?) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(l.teamLoadFailed('$error'), textAlign: TextAlign.center),
        ),
      );
    } else if (!pokemon.hasValue || !bags.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final all = pokemon.requireValue;
      // Left behind by removed members or a reinstalled app.
      final former = {
        for (final p in all) p.ownerUid,
        for (final MapEntry(:key, :value) in bags.requireValue.entries)
          if (value.isNotEmpty) key,
      }.difference(memberUids);
      final uids = [
        if (!isDm) ?myUid,
        for (final m in players)
          if (m.uid != myUid) m.uid,
        if (isDm) ...former,
      ];
      body = uids.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(l.noPlayers, textAlign: TextAlign.center),
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final uid in uids)
                      _TrainerCard(
                        key: ValueKey(uid),
                        uid: uid,
                        team: teamOf(context, ref, all, uid),
                        bag: bags.requireValue[uid] ?? const {},
                        former: former.contains(uid),
                      ),
                  ],
                ),
              ),
            );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.navTeam)),
      body: body,
    );
  }
}

class _TrainerCard extends ConsumerWidget {
  const _TrainerCard({
    super.key,
    required this.uid,
    required this.team,
    required this.bag,
    required this.former,
  });

  final String uid;
  final List<PartyPokemon> team;
  final Map<String, int> bag;
  final bool former;

  Future<void> _addPokemon(BuildContext context, WidgetRef ref) async {
    final cid = ref.read(currentCampaignIdProvider);
    final repo = ref.read(partyRepositoryProvider);
    final srd = ref.read(srdProvider.future);
    final species = await pickSpecies(context, ref);
    if (species == null || cid == null || !context.mounted) return;
    String? id;
    await runSaving(context, () async {
      final block = (await srd).statBlock(species);
      id = await repo.add(
        cid,
        PartyPokemon(
          id: '',
          ownerUid: uid,
          speciesKey: species.key,
          level: block?.minLevel ?? 1,
          hp: block?.hp,
          maxHp: block?.hp,
        ),
      );
    });
    if (id != null && context.mounted) context.go('/team/pokemon/$id');
  }

  Future<void> _transfer(BuildContext context, WidgetRef ref, String to) async {
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null) return;
    await runSaving(
      context,
      () => ref
          .read(partyRepositoryProvider)
          .transferAll(cid, from: uid, to: to, pokemon: team, items: bag),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final canEdit = ref.watch(canEditTrainerProvider(uid));
    final isMe = ref.watch(authUidProvider).value == uid;
    final name = ref.trainerName(context, uid);
    final players = ref.watch(playersProvider);

    return Card.outlined(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            title: Text(name, style: text.titleMedium),
            subtitle: isMe ? Text(l.you) : null,
            trailing: former && players.isNotEmpty
                ? PopupMenuButton<String>(
                    tooltip: l.transferAll,
                    icon: const Icon(Icons.drive_file_move_outlined),
                    onSelected: (to) => _transfer(context, ref, to),
                    itemBuilder: (context) => [
                      PopupMenuItem(enabled: false, child: Text(l.transferAll)),
                      for (final m in players)
                        PopupMenuItem(value: m.uid, child: Text(m.displayName)),
                    ],
                  )
                : null,
          ),
          if (team.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l.teamEmpty, style: text.bodySmall),
            ),
          for (final p in team) _PokemonTile(p),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () => context.go('/team/bag/$uid'),
                  icon: const Icon(Icons.backpack_outlined),
                  label: Text(
                    '${l.bag} · '
                    '${l.bagCount(bag.values.fold(0, (a, b) => a + b))}',
                  ),
                ),
                if (canEdit && !former)
                  FilledButton.tonalIcon(
                    onPressed: () => _addPokemon(context, ref),
                    icon: const Icon(Icons.add),
                    label: Text(l.addPokemon),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PokemonTile extends ConsumerWidget {
  const _PokemonTile(this.pokemon);

  final PartyPokemon pokemon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final species = ref.speciesOf(pokemon);
    final srd = ref.watch(srdProvider).value;
    final speciesName = ref.speciesName(pokemon, lang);
    final tile = ListTile(
      leading: SizedBox.square(
        dimension: 48,
        child: species == null
            ? const Icon(Icons.catching_pokemon)
            : SpeciesArtwork(
                species,
                size: 48,
                shiny: pokemon.shiny,
                silhouette: !ref
                    .visibilityOf(pokemon)
                    .shows(RevealField.artwork),
                form: pokemon.formId == null
                    ? null
                    : srd?.statBlock(species, pokemon.formId),
                heroTag: 'party-${pokemon.id}',
              ),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              ref.displayName(pokemon, lang),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (pokemon.shiny) ...[
            const SizedBox(width: 4),
            Icon(Icons.auto_awesome, size: 16, semanticLabel: l.shiny),
          ],
        ],
      ),
      subtitle: Text(
        [
          l.levelLabel(pokemon.level),
          if (pokemon.nickname.isNotEmpty) speciesName,
          if (pokemon.heldItem case final id?) ?srd?.item(id)?.name(lang),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go('/team/pokemon/${pokemon.id}'),
    );
    if (pokemon.hp == null) return tile;
    return Column(
      children: [
        tile,
        Padding(
          padding: const EdgeInsets.fromLTRB(80, 0, 16, 8),
          child: HpRow(pokemon),
        ),
      ],
    );
  }
}
