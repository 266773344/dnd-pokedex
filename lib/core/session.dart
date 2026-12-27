import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/campaign.dart';
import '../data/models/dex_entry.dart';
import '../data/repositories/campaign_repository.dart';
import '../data/models/dm_notes.dart';
import '../data/models/party.dart';
import '../data/models/region.dart';
import '../data/models/species.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/repositories/custom_species_repository.dart';
import '../data/repositories/dex_repository.dart';
import '../data/repositories/party_repository.dart';
import '../data/repositories/region_repository.dart';
import 'firebase/firebase_setup.dart';
import 'locale.dart';

/// The campaign this device belongs to (persisted), or null → onboarding.
class CurrentCampaignController extends Notifier<String?> {
  static const _key = 'campaignId';

  @override
  String? build() => ref.read(sharedPreferencesProvider).getString(_key);

  Future<void> set(String? campaignId) async {
    state = campaignId;
    final prefs = ref.read(sharedPreferencesProvider);
    if (campaignId == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, campaignId);
    }
  }
}

final currentCampaignIdProvider =
    NotifierProvider<CurrentCampaignController, String?>(
      CurrentCampaignController.new,
    );

final campaignProvider = StreamProvider<Campaign?>((ref) {
  final cid = ref.watch(currentCampaignIdProvider);
  if (cid == null) return Stream.value(null);
  return ref.watch(campaignRepositoryProvider).watchCampaign(cid);
});

/// False once this device has been removed from the campaign.
final membershipProvider = StreamProvider<bool>((ref) {
  final cid = ref.watch(currentCampaignIdProvider);
  final uid = ref.watch(authUidProvider).value;
  if (cid == null || uid == null) return const Stream.empty();
  return ref.watch(campaignRepositoryProvider).watchMembership(cid, uid);
});

final membersProvider = StreamProvider<List<Member>>((ref) {
  final cid = ref.watch(currentCampaignIdProvider);
  if (cid == null) return Stream.value(const []);
  return ref.watch(campaignRepositoryProvider).watchMembers(cid);
});

/// Whether this device is the campaign's DM.
final isDmProvider = Provider<bool>((ref) {
  final uid = ref.watch(authUidProvider).value;
  final campaign = ref.watch(campaignProvider).value;
  return uid != null && campaign != null && campaign.dmUid == uid;
});

/// Discovered species, keyed by species key.
final dexEntriesProvider = StreamProvider<Map<String, DexEntry>>((ref) {
  final cid = ref.watch(currentCampaignIdProvider);
  if (cid == null) return Stream.value(const {});
  return ref.watch(dexRepositoryProvider).watch(cid);
});

/// The DM's latest cry broadcast ("you hear a cry …").
final cryBroadcastProvider = StreamProvider<CryBroadcast?>((ref) {
  final cid = ref.watch(currentCampaignIdProvider);
  if (cid == null) return Stream.value(null);
  return ref.watch(dexRepositoryProvider).watchCryBroadcast(cid);
});

/// All custom species for the DM.
final _allCustomSpeciesProvider = StreamProvider<List<Species>>((ref) {
  final cid = ref.watch(currentCampaignIdProvider);
  if (cid == null) return Stream.value(const []);
  return ref.watch(customSpeciesRepositoryProvider).watchAll(cid);
});

/// One revealed custom species, for players.
final _customSpeciesDocProvider = StreamProvider.family<Species?, String>((
  ref,
  id,
) {
  final cid = ref.watch(currentCampaignIdProvider);
  if (cid == null) return Stream.value(null);
  return ref.watch(customSpeciesRepositoryProvider).watchOne(cid, id);
});

/// The custom species this device may see: all of them for the DM, the
/// revealed ones for players.
final customSpeciesProvider = Provider<List<Species>>((ref) {
  if (ref.watch(isDmProvider)) {
    return ref.watch(_allCustomSpeciesProvider).value ?? const [];
  }
  final keys = ref.watch(dexEntriesProvider).value?.keys ?? const [];
  return [
    for (final key in keys)
      if (Species.isCustomKey(key))
        // Errors (e.g. right after the DM hid it again) count as absent.
        ?ref
            .watch(
              _customSpeciesDocProvider(
                key.substring(Species.customPrefix.length),
              ),
            )
            .value,
  ]..sort((a, b) => a.number.compareTo(b.number));
});

/// The bundled catalog plus this campaign's custom species. Use this for
/// anything that looks species up by key.
final dexCatalogProvider = Provider<AsyncValue<Catalog>>((ref) {
  final custom = ref.watch(customSpeciesProvider);
  return ref.watch(catalogProvider).whenData((c) => c.withCustom(custom));
});

/// The DM's own regions.
final customRegionsProvider = StreamProvider<List<Region>>((ref) {
  final cid = ref.watch(currentCampaignIdProvider);
  if (cid == null) return Stream.value(const []);
  return ref.watch(regionRepositoryProvider).watch(cid);
});

/// Mainline regions followed by the DM's own ones.
final regionsProvider = Provider<List<Region>>(
  (ref) => [...Region.mainline, ...?ref.watch(customRegionsProvider).value],
);

/// Every trainer's Pokémon.
final partyPokemonProvider = StreamProvider<List<PartyPokemon>>((ref) {
  final cid = ref.watch(currentCampaignIdProvider);
  if (cid == null) return Stream.value(const []);
  return ref.watch(partyRepositoryProvider).watchPokemon(cid);
});

/// Item counts by trainer uid.
final bagsProvider = StreamProvider<Map<String, Map<String, int>>>((ref) {
  final cid = ref.watch(currentCampaignIdProvider);
  if (cid == null) return Stream.value(const {});
  return ref.watch(partyRepositoryProvider).watchBags(cid);
});

/// The DM's private notes for a species (only readable by the DM).
final dmNotesProvider = StreamProvider.family<DmNotes, String>((ref, key) {
  final cid = ref.watch(currentCampaignIdProvider);
  if (cid == null || !ref.watch(isDmProvider)) {
    return Stream.value(const DmNotes());
  }
  return ref.watch(customSpeciesRepositoryProvider).watchNotes(cid, key);
});
