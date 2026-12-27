import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/data/models/dex_region.dart';
import 'package:pokedex/data/models/species.dart';
import 'package:pokedex/data/repositories/dex_region_repository.dart';
import 'package:pokedex/features/dex/dex_filter.dart';

import 'helpers.dart';

void main() {
  test('every mainline species has a region', () async {
    final catalog = await loadCatalog();
    final ids = {for (final r in DexRegion.mainline) r.id};
    for (final s in catalog.species) {
      expect(ids, contains(s.region), reason: s.name('de'));
    }
    String? region(int n) => catalog.byKey('$n')!.region;
    expect(
      [region(151), region(152), region(495)],
      ['kanto', 'johto', 'unova'],
    );
    // Generation 8, but from Hisui.
    expect(
      [region(898), region(899), region(905)],
      ['galar', 'hisui', 'hisui'],
    );
  });

  test('region and shiny picture survive the Firestore round trip', () {
    final json = {
      'number': 1,
      'names': {'de': 'Flammkatz'},
      'types': ['fire'],
      'region': 'r1',
      'shinyImage': 'iVBORw==',
    };
    final s = Species.fromCustomJson('m1', json);
    expect(s.region, 'r1');
    expect(s.hasShiny, isTrue);
    expect(s.toCustomJson(), containsPair('region', 'r1'));
    expect(s.toCustomJson(), containsPair('shinyImage', 'iVBORw=='));
    // Made with an older app version.
    final old = Species.fromCustomJson('m2', {...json}..remove('shinyImage'));
    expect(old.hasShiny, isFalse);
  });

  test('filterDex keeps only the chosen region', () async {
    final catalog = await loadCatalog();
    final items = filterDex(
      species: catalog.species,
      entries: const {},
      isDm: true,
      filter: const DexFilter(region: 'johto'),
    );
    expect(items, hasLength(100));
    expect(items.first.species.number, 152);
  });

  testWidgets('the DM adds a region for a fakemon and filters by it', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    late String regionId;
    await tester.runAsync(() async {
      regionId = await DexRegionRepository(db).add('c1', 'Finsterwald');
      await db.doc('campaigns/c1/customSpecies/m1').set({
        'number': 1,
        'names': {'de': 'Flammkatz'},
        'types': ['fire'],
        'region': regionId,
      });
    });
    await pumpApp(tester, size: const Size(400, 1200), firestore: db);
    await tester.tap(find.text('Region'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finsterwald'));
    await tester.pumpAndSettle();
    expect(find.text('Flammkatz'), findsOneWidget);
    expect(find.text('Bisasam'), findsNothing);

    // Create another one from the management screen.
    await tester.tap(find.text('Finsterwald'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eigene Regionen verwalten'));
    await tester.pumpAndSettle();
    expect(find.text('1 Pokémon'), findsOneWidget);
    await tester.tap(find.text('Neue Region'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Nebelküste');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(find.text('Nebelküste'), findsOneWidget);
  });

  testWidgets('players don’t see regions they haven’t met', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.runAsync(
      () => DexRegionRepository(db).add('c1', 'Geheimland'),
    );
    await pumpApp(
      tester,
      size: const Size(400, 1200),
      isDm: false,
      firestore: db,
    );
    await tester.tap(find.text('Region'));
    await tester.pumpAndSettle();
    expect(find.text('Kanto'), findsOneWidget);
    expect(find.text('Geheimland'), findsNothing);
    expect(find.text('Eigene Regionen verwalten'), findsNothing);
  });
}
