import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/campaign.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/party.dart';
import '../../data/models/species.dart';
import '../../data/repositories/srd_repository.dart';
import '../../l10n/gen/app_localizations.dart';

/// Whether this device may change what belongs to trainer [uid].
final canEditTrainerProvider = Provider.family<bool, String>(
  (ref, uid) =>
      ref.watch(isDmProvider) || ref.watch(authUidProvider).value == uid,
);

extension PartyNames on WidgetRef {
  /// What this device may know about the Pokémon's species. A split party
  /// can own Pokémon the others haven't discovered.
  DexVisibility visibilityOf(PartyPokemon p) => DexVisibility(
    entry: watch(dexEntriesProvider).value?[p.speciesKey],
    isDm: watch(isDmProvider),
  );

  /// Null while loading, or for a species that isn't revealed yet.
  Species? speciesOf(PartyPokemon p) => visibilityOf(p).listed
      ? watch(dexCatalogProvider).value?.byKey(p.speciesKey)
      : null;

  /// "Alola-Vulpix", "Glumanda" or "???".
  String speciesName(PartyPokemon p, String lang) {
    final species = speciesOf(p);
    if (species == null) return '???';
    final srd = watch(srdProvider).value;
    final form = p.formId == null ? null : srd?.statBlock(species, p.formId);
    return form?.name(lang) ?? species.name(lang);
  }

  String displayName(PartyPokemon p, String lang) =>
      p.nickname.isNotEmpty ? p.nickname : speciesName(p, lang);

  String trainerName(BuildContext context, String uid) =>
      (watch(membersProvider).value ?? const <Member>[])
          .where((m) => m.uid == uid)
          .firstOrNull
          ?.displayName ??
      AppLocalizations.of(context).formerTrainer;
}

/// Sorted by level (highest first), then name.
List<PartyPokemon> teamOf(
  BuildContext context,
  WidgetRef ref,
  List<PartyPokemon> all,
  String uid,
) {
  final lang = context.lang;
  return all.where((p) => p.ownerUid == uid).toList()..sort((a, b) {
    final byLevel = b.level.compareTo(a.level);
    if (byLevel != 0) return byLevel;
    final byName = ref.displayName(a, lang).compareTo(ref.displayName(b, lang));
    return byName != 0 ? byName : a.id.compareTo(b.id);
  });
}
