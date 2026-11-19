import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/core/audio/cry_player.dart';
import 'package:pokedex/data/models/campaign.dart';
import 'package:pokedex/data/models/dex_entry.dart';
import 'package:pokedex/data/models/party.dart';
import 'package:pokedex/data/repositories/dex_repository.dart';
import 'package:pokedex/data/repositories/party_repository.dart';

import 'helpers.dart';

const _ash = Member(uid: 'player', displayName: 'Ash');
const _misty = Member(uid: 'p2', displayName: 'Misty');
const _members = [Member(uid: 'dm', displayName: 'Oak'), _ash, _misty];

void main() {
  group('audience', () {
    test('entries without an audience count as everyone and need backfill', () {
      final old = DexEntry.fromJson('25', {'level': 1});
      expect(old.audience, Audience.all);
      expect(old.audienceMissing, isTrue);
      final split = DexEntry.fromJson('25', {
        'level': 1,
        'audience': ['p2'],
      });
      expect(split.audienceMissing, isFalse);
      expect(Audience.includes(split.audience, 'p2'), isTrue);
      expect(Audience.includes(split.audience, 'player'), isFalse);
    });

    test('broadcasts only play for their audience', () {
      const cry = CrySource(['x']);
      const a = CryBroadcast(source: cry, nonce: '1');
      const forMisty = CryBroadcast(source: cry, nonce: '2', audience: ['p2']);
      bool plays(String uid) => shouldPlayBroadcast(
        a,
        forMisty,
        initialLoad: false,
        isDm: false,
        uid: uid,
      );
      expect(plays('p2'), isTrue);
      expect(plays('player'), isFalse);
    });

    test('players only get dex entries shared with them', () async {
      final db = FakeFirebaseFirestore();
      final repo = DexRepository(db);
      await repo.setLevel('c1', '25', DexLevel.seen);
      await repo.setLevel('c1', '7', DexLevel.seen, audience: ['p2']);
      Future<Set<String>> keys({String? uid}) async =>
          (await repo.watch('c1', playerUid: uid).first).keys.toSet();
      expect(await keys(), {'25', '7'});
      expect(await keys(uid: 'p2'), {'25', '7'});
      expect(await keys(uid: 'player'), {'25'});

      await repo.setAudience('c1', '7', Audience.all);
      expect(await keys(uid: 'player'), {'25', '7'});
    });

    test('the DM backfills old entries', () async {
      final db = FakeFirebaseFirestore();
      await db.doc('campaigns/c1/dex/1').set({'level': 2, 'fields': []});
      await DexRepository(db).backfillAudience('c1', ['1']);
      expect((await db.doc('campaigns/c1/dex/1').get()).data()!['audience'], [
        'all',
      ]);
    });
  });

  testWidgets('the DM narrows who sees a Pokémon', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.runAsync(
      () => db.doc('campaigns/c1/dex/25').set({
        'level': 1,
        'fields': [],
        'audience': ['all'],
      }),
    );
    await pumpApp(
      tester,
      firestore: db,
      members: _members,
      entries: {'25': const DexEntry(key: '25', level: DexLevel.seen)},
    );
    await tester.enterText(find.byType(SearchBar), 'Pikachu');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pikachu').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Sichtbar für: Alle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sichtbar für: Alle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nur bestimmte Spieler'));
    await tester.pumpAndSettle();
    expect(find.text('Oak'), findsNothing); // The DM isn't a choice.
    await tester.tap(find.text('Misty'));
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final doc = await tester.runAsync(
      () => db.doc('campaigns/c1/dex/25').get(),
    );
    expect(doc!.data()!['audience'], ['p2']);
  });

  testWidgets('players add their own Pokémon and track HP', (tester) async {
    final db = FakeFirebaseFirestore();
    await pumpApp(
      tester,
      isDm: false,
      firestore: db,
      members: _members,
      entries: {'25': const DexEntry(key: '25', level: DexLevel.caught)},
    );
    await tester.tap(find.text('Team').last);
    await tester.pumpAndSettle();
    expect(find.text('Dein Team'), findsOneWidget);
    expect(find.text('Misty'), findsOneWidget);

    await tester.tap(find.text('Pokémon hinzufügen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pokémon wählen'));
    await tester.pumpAndSettle();
    // Only known Pokémon can be picked.
    expect(find.text('Bisasam'), findsNothing);
    await tester.tap(find.text('Pikachu'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Spitzname'),
      'Blitz',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Max. TP'), '20');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Blitz'), findsOneWidget);
    expect(find.text('TP 20 / 20'), findsOneWidget);
    await tester.tap(find.byTooltip('1 TP abziehen'));
    await tester.pumpAndSettle();
    expect(find.text('TP 19 / 20'), findsOneWidget);

    final mons = await tester.runAsync(
      () => db.collection('campaigns/c1/team').get(),
    );
    final mon = TeamMon.fromJson(mons!.docs.single.id, mons.docs.single.data());
    expect(mon.ownerUid, 'player');
    expect(mon.hp, 19);
  });

  testWidgets("players can't edit others' Pokémon", (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.runAsync(
      () => PartyRepository(db).saveTeamMon(
        'c1',
        const TeamMon(
          id: '',
          ownerUid: 'p2',
          speciesKey: '25',
          nickname: 'Funki',
          hp: 5,
          maxHp: 10,
        ),
      ),
    );
    await pumpApp(
      tester,
      isDm: false,
      firestore: db,
      members: _members,
      entries: {'25': const DexEntry(key: '25', level: DexLevel.caught)},
    );
    await tester.tap(find.text('Team').last);
    await tester.pumpAndSettle();
    expect(find.text('Funki'), findsOneWidget);
    expect(find.byTooltip('1 TP abziehen'), findsNothing);
  });

  testWidgets('the DM logs an encounter and reveals what was met', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    await pumpApp(tester, firestore: db, members: _members);
    await tester.tap(find.text('Logbuch').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Begegnung eintragen'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Ort'), 'Route 1');
    await tester.tap(find.text('Pokémon hinzufügen'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Name oder Nummer suchen'),
      'Taubsi',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Taubsi').last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Neue Pokémon im Pokédex freischalten'), findsOneWidget);
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Route 1'), findsOneWidget);
    expect(find.text('Taubsi'), findsOneWidget);
    final dex = await tester.runAsync(
      () => db.doc('campaigns/c1/dex/16').get(),
    );
    expect(dex!.data()!['level'], DexLevel.seen.value);
    expect(dex.data()!['audience'], ['all']);
  });

  testWidgets('players see unknown Pokémon in the log as ???', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.runAsync(
      () => PartyRepository(db).saveEncounter(
        'c1',
        Encounter(
          id: '',
          at: DateTime(2026, 11, 1),
          place: 'Mondberg',
          speciesKeys: const ['35', '41'],
          outcome: EncounterOutcome.fled,
        ),
      ),
    );
    await pumpApp(
      tester,
      isDm: false,
      firestore: db,
      members: _members,
      entries: {'41': const DexEntry(key: '41', level: DexLevel.seen)},
    );
    await tester.tap(find.text('Logbuch').last);
    await tester.pumpAndSettle();
    expect(find.text('Mondberg'), findsOneWidget);
    expect(find.text('Zubat'), findsOneWidget);
    expect(find.text('Piepi'), findsNothing);
    expect(find.text('???'), findsOneWidget);
    expect(find.text('Begegnung eintragen'), findsNothing);
  });
}
