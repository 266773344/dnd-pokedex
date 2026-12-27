import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app.dart';
import 'package:pokedex/core/audio/cry_player.dart';
import 'package:pokedex/core/audio/sound_effects.dart';
import 'package:pokedex/core/firebase/firebase_setup.dart';
import 'package:pokedex/core/locale.dart';
import 'package:pokedex/core/media_cache.dart';
import 'package:pokedex/core/session.dart';
import 'package:pokedex/data/models/campaign.dart';
import 'package:pokedex/data/models/dex_entry.dart';
import 'package:pokedex/data/repositories/catalog_repository.dart';
import 'package:pokedex/data/repositories/srd_repository.dart';
import 'package:pokedex/features/dex/widgets/species_artwork.dart';
import 'package:shared_preferences/shared_preferences.dart';

Catalog? _catalog;

Future<Catalog> loadCatalog() async =>
    _catalog ??= await Catalog.load(rootBundle);

SrdCatalog? _srd;

Future<SrdCatalog> loadSrd() async =>
    _srd ??= await SrdCatalog.load(rootBundle);

const testCampaign = Campaign(
  id: 'c1',
  name: 'Kanto',
  dmUid: 'dm',
  joinCode: 'ABC234',
);

/// Pumps the whole app without Firebase: the session providers are faked.
Future<void> pumpApp(
  WidgetTester tester, {
  Size size = const Size(360, 780),
  bool isDm = true,
  bool inCampaign = true,
  Map<String, DexEntry> entries = const {},
  bool isMember = true,
  FakeCryPlayer? cryPlayer,
  FakeSoundEffects? soundEffects,
  FakeFirebaseFirestore? firestore,
  List<Member> members = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'locale': 'de',
    if (inCampaign) 'campaignId': testCampaign.id,
  });
  final prefs = await SharedPreferences.getInstance();
  final catalog = await tester.runAsync(loadCatalog);
  final srd = await tester.runAsync(loadSrd);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firestoreProvider.overrideWithValue(
          firestore ?? FakeFirebaseFirestore(),
        ),
        networkImagesEnabledProvider.overrideWithValue(false),
        catalogProvider.overrideWith((ref) => catalog!),
        srdProvider.overrideWith((ref) => srd!),
        authUidProvider.overrideWith(
          (ref) => Stream.value(isDm ? 'dm' : 'player'),
        ),
        campaignProvider.overrideWith((ref) => Stream.value(testCampaign)),
        membersProvider.overrideWith((ref) => Stream.value(members)),
        membershipProvider.overrideWith((ref) => Stream.value(isMember)),
        dexEntriesProvider.overrideWith((ref) => Stream.value(entries)),
        cryBroadcastProvider.overrideWith((ref) => Stream.value(null)),
        cryPlayerProvider.overrideWithValue(cryPlayer ?? FakeCryPlayer()),
        soundEffectsProvider.overrideWithValue(
          soundEffects ?? FakeSoundEffects(),
        ),
        mediaPrefetchEnabledProvider.overrideWithValue(false),
      ],
      child: const PokedexApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Records which Pokédex sounds would have played.
class FakeSoundEffects implements SoundEffects {
  final played = <SoundEffect>[];

  @override
  Future<void> play(SoundEffect effect) async => played.add(effect);
}

/// Records what would have been played.
class FakeCryPlayer implements CryPlayer {
  final played = <CrySource>[];

  @override
  Future<void> play(CrySource source) async => played.add(source);

  @override
  Future<void> stop() async {}
}
