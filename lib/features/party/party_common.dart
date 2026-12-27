import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/firebase_setup.dart';
import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/campaign.dart';
import '../../data/models/party.dart';
import '../../data/models/species.dart';
import '../../data/repositories/srd_repository.dart';
import '../../l10n/gen/app_localizations.dart';

/// The players of the campaign (everyone but the DM).
final playersProvider = Provider<List<Member>>((ref) {
  final dmUid = ref.watch(campaignProvider).value?.dmUid;
  return [
    for (final m in ref.watch(membersProvider).value ?? const <Member>[])
      if (m.uid != dmUid) m,
  ];
});

/// Whether this device may change what belongs to trainer [uid].
final canEditTrainerProvider = Provider.family<bool, String>(
  (ref, uid) =>
      ref.watch(isDmProvider) || ref.watch(authUidProvider).value == uid,
);

extension PartyNames on WidgetRef {
  /// Null while loading, or for a custom species that isn't revealed yet.
  Species? speciesOf(PartyPokemon p) =>
      watch(dexCatalogProvider).value?.byKey(p.speciesKey);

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
