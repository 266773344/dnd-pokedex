import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dialogs.dart';
import '../../core/session.dart';
import '../../data/models/party.dart';
import '../../data/repositories/party_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'party_common.dart';

/// A Pokémon's hit points with a bar, and ± buttons for whoever may edit it.
class HpRow extends ConsumerWidget {
  const HpRow(this.pokemon, {super.key, this.onEditMax});

  final PartyPokemon pokemon;

  /// Shows a button for changing the maximum.
  final VoidCallback? onEditMax;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final canEdit = ref.watch(canEditTrainerProvider(pokemon.ownerUid));
    final cid = ref.watch(currentCampaignIdProvider);
    final PartyPokemon(:hp, :maxHp) = pokemon;

    void change(int delta) {
      if (cid == null) return;
      runSaving(
        context,
        () => ref.read(partyRepositoryProvider).update(cid, pokemon, {
          'hp': pokemon.hpAfter(delta),
        }),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                [
                  l.dndHp,
                  if (hp == null) '–' else '$hp',
                  if (maxHp != null) '/ $maxHp',
                ].join(' '),
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            if (canEdit && hp != null) ...[
              IconButton.outlined(
                visualDensity: VisualDensity.compact,
                tooltip: l.hpMinus,
                onPressed: hp > 0 ? () => change(-1) : null,
                icon: const Icon(Icons.remove),
              ),
              IconButton.outlined(
                visualDensity: VisualDensity.compact,
                tooltip: l.hpPlus,
                onPressed: maxHp == null || hp < maxHp ? () => change(1) : null,
                icon: const Icon(Icons.add),
              ),
            ],
            if (onEditMax != null)
              IconButton(
                tooltip: l.maxHp,
                onPressed: onEditMax,
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
        if (hp != null && maxHp != null && maxHp > 0)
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
    );
  }
}
