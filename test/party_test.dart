import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/data/models/campaign.dart';
import 'package:pokedex/data/models/dex_entry.dart';
import 'package:pokedex/data/models/party.dart';
import 'package:pokedex/data/repositories/party_repository.dart';
import 'package:pokedex/features/party/bag_screen.dart';

import 'helpers.dart';

const _members = [
  Member(uid: 'dm', displayName: 'Meister'),
  Member(uid: 'player', displayName: 'Ash'),
  Member(uid: 'p2', displayName: 'Misty'),
];
const _pikachu = PartyPokemon(
  id: '',
  ownerUid: 'player',
  speciesKey: '25',
  nickname: 'Blitz',
  level: 5,
  moves: ['thunder-shock'],
);

Future<Map<String, dynamic>> _pokemon(
  WidgetTester tester,
  FakeFirebaseFirestore db,
) async =>
    (await tester.runAsync(() => db.collection('campaigns/c1/pokemon').get()))!
        .docs
        .single
        .data();

void main() {
  group('repository', () {
    late FakeFirebaseFirestore db;
    late PartyRepository repo;
    setUp(() {
      db = FakeFirebaseFirestore();
      repo = PartyRepository(db);
    });

    test('bags count up, down and drop empty items', () async {
      Future<void> change(int delta, int current) =>
          repo.changeItem('c1', 'p', 'potion', delta: delta, current: current);
      await change(1, 0);
      await change(2, 1);
      expect((await repo.watchBags('c1').first)['p'], {'potion': 3});
      await repo.changeItem('c1', 'p', 'Steelium-z', delta: 1, current: 0);
      await change(-1, 3);
      expect((await repo.watchBags('c1').first)['p'], {
        'potion': 2,
        'Steelium-z': 1,
      });
      await change(-2, 2);
      expect((await repo.watchBags('c1').first)['p'], {'Steelium-z': 1});
    });

    test('Pokémon survive the round trip', () async {
      final id = await repo.add('c1', _pikachu);
      final back = (await repo.watchPokemon('c1').first).single;
      expect(back.id, id);
      expect(back.toJson(), _pikachu.toJson());
    });

    test('everything can be handed to another trainer', () async {
      await repo.add('c1', _pikachu);
      await repo.changeItem('c1', 'player', 'potion', delta: 2, current: 0);
      await repo.changeItem('c1', 'p2', 'potion', delta: 1, current: 0);
      await repo.transferAll(
        'c1',
        from: 'player',
        to: 'p2',
        pokemon: await repo.watchPokemon('c1').first,
        items: const {'potion': 2},
      );
      expect((await repo.watchPokemon('c1').first).single.ownerUid, 'p2');
      expect(await repo.watchBags('c1').first, {
        'p2': {'potion': 3},
      });
    });
  });

  testWidgets('a player adds a discovered Pokémon and teaches it a TM', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    await pumpApp(
      tester,
      size: const Size(400, 2400),
      isDm: false,
      firestore: db,
      members: _members,
      entries: {'25': const DexEntry(key: '25', level: DexLevel.caught)},
    );
    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
    // Own card first; other trainers' teams can't be changed.
    expect(find.text('Misty'), findsOneWidget);
    expect(find.text('Meister'), findsNothing);
    expect(find.text('Pokémon hinzufügen'), findsOneWidget);

    await tester.tap(find.text('Pokémon hinzufügen'));
    await tester.pumpAndSettle();
    expect(find.text('Bisasam'), findsNothing);
    await tester.tap(find.text('Pikachu').last);
    await tester.pumpAndSettle();
    expect((await _pokemon(tester, db))['ownerUid'], 'player');

    await tester.tap(find.text('Attacke hinzufügen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TMs').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(SearchBar).last, 'Donnerblitz');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hinzufügen').first);
    await tester.pumpAndSettle();
    expect((await _pokemon(tester, db))['moves'], ['thunderbolt']);
    expect(find.text('Attacken (1)'), findsOneWidget);

    await tester.tap(find.text('Kein Item'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(SearchBar).last, 'Kugelblitz');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hinzufügen').first);
    await tester.pumpAndSettle();
    expect((await _pokemon(tester, db))['heldItem'], 'light-ball');
    expect(find.text('Kugelblitz'), findsOneWidget);
  });

  testWidgets('players see but cannot change others’ Pokémon', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.runAsync(
      () =>
          PartyRepository(db)
              .add('c1', {..._pikachu.toJson(), 'ownerUid': 'p2'}.asPokemon),
    );
    await pumpApp(
      tester,
      size: const Size(400, 2400),
      isDm: false,
      firestore: db,
      members: _members,
    );
    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blitz'));
    await tester.pumpAndSettle();
    expect(find.text('Donnerschock'), findsWidgets);
    expect(find.text('Attacke hinzufügen'), findsNothing);
    expect(find.byTooltip('Freilassen'), findsNothing);
  });

  testWidgets('the DM gives a player an item', (tester) async {
    final db = FakeFirebaseFirestore();
    await pumpApp(
      tester,
      size: const Size(400, 1200),
      firestore: db,
      members: _members,
    );
    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Beutel').first);
    await tester.pumpAndSettle();
    expect(find.byType(BagScreen), findsOneWidget);
    await tester.tap(find.text('Item hinzufügen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hinzufügen').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mehr'));
    await tester.pumpAndSettle();
    expect(find.text('Pokéball'), findsOneWidget);
    final bag = await tester.runAsync(
      () => db.doc('campaigns/c1/bags/player').get(),
    );
    expect(bag!.data(), {
      'items': {'poke-ball': 2},
    });
  });
}

extension on Map<String, dynamic> {
  PartyPokemon get asPokemon => PartyPokemon.fromJson('', this);
}
