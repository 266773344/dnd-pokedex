import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/core/audio/cry_player.dart';
import 'package:pokedex/data/models/cry_spec.dart';
import 'package:pokedex/data/models/dex_entry.dart';
import 'package:pokedex/data/models/dm_notes.dart';
import 'package:pokedex/data/models/localized.dart';
import 'package:pokedex/data/models/species.dart';
import 'package:pokedex/data/repositories/custom_species_repository.dart';
import 'package:pokedex/features/admin/custom_species_editor.dart';

import 'helpers.dart';

const _cry = CrySpec(bases: [25, 133], pitch: 1.3, speed: 0.8, seed: 7);

final _flammkatz = Species(
  key: 'custom-m1',
  number: 1,
  names: const LocalizedText({'de': 'Flammkatz'}),
  genus: const LocalizedText({'de': 'Glutkatzen-Pokémon'}),
  flavor: const LocalizedText({'de': 'Schnurrt Funken.'}),
  types: const ['fire'],
  heightDm: 6,
  weightHg: 85,
  genderRate: 4,
  abilities: const [SpeciesAbility(id: 'Glutpelz', hidden: false)],
  stats: const {'hp': 50, 'speed': 80},
  isCustom: true,
  imageBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]),
  crySpec: _cry,
);

Future<FakeFirebaseFirestore> _seeded() async {
  final db = FakeFirebaseFirestore();
  await db.doc('campaigns/c1/customSpecies/m1').set(_flammkatz.toCustomJson());
  await db.doc('campaigns/c1/customSpecies/m2').set({
    ..._flammkatz.toCustomJson(),
    'number': 2,
    'names': {'de': 'Geheimling'},
  });
  return db;
}

final _editorScroll = find
    .descendant(
      of: find.byType(CustomSpeciesEditor),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  group('CrySpec', () {
    test('rolling is deterministic and stays in range', () {
      for (var seed = 0; seed < 300; seed++) {
        final a = CrySpec.roll(seed);
        expect(CrySpec.roll(seed).toJson(), a.toJson());
        expect(a.bases.length, inInclusiveRange(1, 2));
        expect(a.bases.toSet().length, a.bases.length);
        for (final b in a.bases) {
          expect(b, inInclusiveRange(1, CrySpec.maxBase));
        }
        expect(a.pitch, inInclusiveRange(0.6, 1.6));
        expect(a.speed, inInclusiveRange(0.7, 1.4));
      }
    });

    test('custom species play their layered, pitched cry', () {
      expect(
        CrySource.of(_flammkatz),
        CrySource(
          [Species.modernCryUrl(25), Species.modernCryUrl(133)],
          pitch: 1.3,
          speed: 0.8,
        ),
      );
      expect(_flammkatz.cryUrl, isNull);
      expect(_flammkatz.artworkUrl, isNull);
    });
  });

  test('custom species survive the Firestore round trip', () {
    final back = Species.fromCustomJson('m1', _flammkatz.toCustomJson());
    expect(back.key, 'custom-m1');
    expect(back.customId, 'm1');
    expect(back.displayNumber, '#C001');
    expect(back.toCustomJson(), _flammkatz.toCustomJson());
    expect(back.imageBytes, _flammkatz.imageBytes);
  });

  group('repository', () {
    test('save creates new species and delete cleans up', () async {
      final db = FakeFirebaseFirestore();
      final repo = CustomSpeciesRepository(db);
      final fresh = Species.fromCustomJson('', _flammkatz.toCustomJson());
      final key = await repo.save('c1', fresh);
      expect(key, startsWith('custom-'));
      final id = key.substring('custom-'.length);
      await db.doc('campaigns/c1/dex/$key').set({'level': 1, 'fields': []});
      await repo.saveNotes('c1', key, const DmNotes(hp: '20'));

      await repo.delete('c1', id);
      for (final path in [
        'campaigns/c1/customSpecies/$id',
        'campaigns/c1/dex/$key',
        'campaigns/c1/dmPrivate/$key',
      ]) {
        expect((await db.doc(path).get()).exists, isFalse, reason: path);
      }
    });

    test('empty notes delete the document', () async {
      final db = FakeFirebaseFirestore();
      final repo = CustomSpeciesRepository(db);
      await repo.saveNotes('c1', '25', const DmNotes(notes: ' Boss '));
      expect((await db.doc('campaigns/c1/dmPrivate/25').get()).data(), {
        'notes': 'Boss',
      });
      await repo.saveNotes('c1', '25', const DmNotes());
      expect((await db.doc('campaigns/c1/dmPrivate/25').get()).exists, isFalse);
    });
  });

  testWidgets('the DM sees all custom species after the mainline ones', (
    tester,
  ) async {
    final db = await tester.runAsync(_seeded);
    await pumpApp(tester, firestore: db);
    await tester.enterText(find.byType(SearchBar), 'Flammkatz');
    await tester.pumpAndSettle();
    expect(find.text('#C001'), findsOneWidget);
    expect(find.text('Eigenes Pokémon'), findsOneWidget);

    await tester.tap(find.text('Flammkatz').last);
    await tester.pumpAndSettle();
    expect(find.text('Schnurrt Funken.'), findsOneWidget);
    expect(find.text('Pokémon bearbeiten'), findsOneWidget);
    expect(find.text('DM-Notizen (nur für dich)'), findsOneWidget);
  });

  testWidgets('players only get revealed custom species', (tester) async {
    final db = await tester.runAsync(_seeded);
    await pumpApp(
      tester,
      isDm: false,
      firestore: db,
      entries: {
        'custom-m1': const DexEntry(key: 'custom-m1', level: DexLevel.caught),
      },
    );
    expect(find.text('Flammkatz'), findsOneWidget);
    expect(find.text('Geheimling'), findsNothing);
    expect(find.text('Eigenes Pokémon'), findsNothing);

    await tester.tap(find.text('Flammkatz'));
    await tester.pumpAndSettle();
    expect(find.text('Pokémon bearbeiten'), findsNothing);
    expect(find.text('DM-Notizen (nur für dich)'), findsNothing);
  });

  testWidgets('the DM creates a custom species in the editor', (tester) async {
    final db = FakeFirebaseFirestore();
    final player = FakeCryPlayer();
    await pumpApp(tester, firestore: db, cryPlayer: player);
    await tester.tap(find.text('Eigenes Pokémon'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(find.text('Pflichtfeld'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Name'),
      'Blubbfisch',
    );
    await tester.scrollUntilVisible(
      find.text('Wasser'),
      200,
      scrollable: _editorScroll,
    );
    await tester.ensureVisible(find.text('Wasser'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wasser'));
    await tester.scrollUntilVisible(
      find.text('Würfeln'),
      200,
      scrollable: _editorScroll,
    );
    await tester.ensureVisible(find.text('Würfeln'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Würfeln'));
    await tester.pumpAndSettle();
    expect(player.played, hasLength(1));

    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    final docs = (await tester.runAsync(
      () => db.collection('campaigns/c1/customSpecies').get(),
    ))!.docs;
    expect(docs, hasLength(1));
    final saved = Species.fromCustomJson(docs.single.id, docs.single.data());
    expect(saved.name('de'), 'Blubbfisch');
    expect(saved.types, ['water']);
    expect(saved.number, 1);
    expect(saved.crySpec, isNotNull);
    // Back on the detail page of the new species.
    expect(find.text('Blubbfisch'), findsWidgets);
    expect(find.text('#C001'), findsOneWidget);
  });

  testWidgets('leaving the editor with unsaved changes asks first', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Eigenes Pokémon'));
    await tester.pumpAndSettle();

    // Untouched: leaves straight away.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Eigenes Pokémon'), findsOneWidget);
    expect(find.byType(CustomSpeciesEditor), findsNothing);

    await tester.tap(find.text('Eigenes Pokémon'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'X');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Ungespeicherte Änderungen verwerfen?'), findsOneWidget);
    await tester.tap(find.text('Weiter bearbeiten'));
    await tester.pumpAndSettle();
    expect(find.byType(CustomSpeciesEditor), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verwerfen'));
    await tester.pumpAndSettle();
    expect(find.byType(CustomSpeciesEditor), findsNothing);
  });
}
