import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/data/models/campaign.dart';
import 'package:pokedex/data/models/dex_entry.dart';
import 'package:pokedex/data/models/region.dart';
import 'package:pokedex/data/repositories/region_repository.dart';

import 'helpers.dart';

const _members = [
  Member(uid: 'dm', displayName: 'Oak'),
  Member(uid: 'player', displayName: 'Ash'),
  Member(uid: 'p2', displayName: 'Misty'),
];
const _players = ['player', 'p2'];

const _a = MapPlace(
  id: 'a',
  name: 'Alabastia',
  x: 0.3,
  y: 0.6,
  audience: ['all'],
);
const _b = MapPlace(id: 'b', name: 'Vertania', x: 0.7, y: 0.2);

Future<RegionMap> _load(FakeFirebaseFirestore db) async {
  final repo = RegionRepository(db);
  return RegionMap(
    places: await repo.watchPlaces('c1').first,
    markers: await repo.watchMarkers('c1').first,
  );
}

Future<RegionMap> _loadIn(
  WidgetTester tester,
  FakeFirebaseFirestore db,
) async => (await tester.runAsync(() => _load(db)))!;

/// Taps the region image at fractions ([x], [y]) of its size.
Future<void> _tapImage(WidgetTester tester, double x, double y) async {
  final rect = tester.getRect(find.byKey(const ValueKey('region-image')));
  await tester.tapAt(
    Offset(rect.left + rect.width * x, rect.top + rect.height * y),
  );
  await tester.pumpAndSettle();
}

Future<void> _openMap(WidgetTester tester) async {
  await tester.tap(find.text('Karte').last);
  await tester.pumpAndSettle();
}

void main() {
  group('model', () {
    test('json round trip; places start undiscovered', () {
      final p = MapPlace.fromJson('b', _b.toJson());
      expect(p.name, 'Vertania');
      expect((p.x, p.y), (0.7, 0.2));
      expect(p.hidden, isTrue);
    });

    test('positions stay on the image', () {
      final p = MapPlace.fromJson('x', {'name': 'Alt', 'x': 12, 'y': -3});
      expect((p.x, p.y), (1.0, 0.0));
      final m = PartyMarker.fromJson('m', {'placeId': 'old'});
      expect((m.x, m.y), (0.5, 0.5));
      expect(m.audience, Audience.all);
    });
  });

  group('the party', () {
    test('is placed as one group and can be split and gathered', () async {
      final db = FakeFirebaseFirestore();
      final repo = RegionRepository(db);
      await repo.placeParty('c1', 0.4, 0.5, await _load(db));
      var map = await _load(db);
      expect(map.markers.single.audience, Audience.all);

      await repo.splitParty(
        'c1',
        from: map.markers.single,
        group: ['p2'],
        playerUids: _players,
      );
      map = await _load(db);
      final groups = {
        for (final m in map.markers) m.audience.join(','): (m.x, m.y),
      };
      expect(groups.keys.toSet(), {'player', 'p2'});
      expect(groups['player'], (0.4, 0.5));
      expect(groups['p2']!.$1, closeTo(0.43, 1e-9));

      // Players only get their own group's pin.
      final ash = await repo.watchMarkers('c1', playerUid: 'player').first;
      expect(ash.single.audience, ['player']);

      final misty = map.markers.firstWhere((m) => m.audience.contains('p2'));
      await repo.moveMarker('c1', misty.id, 0.9, 0.1);
      await repo.placeParty('c1', 0.9, 0.1, await _load(db));
      map = await _load(db);
      expect(map.markers.single.id, 'party');
      expect(map.markers.single.audience, Audience.all);
      expect((map.markers.single.x, map.markers.single.y), (0.9, 0.1));
    });

    test("splitting off everyone or no one doesn't split", () async {
      final db = FakeFirebaseFirestore();
      final repo = RegionRepository(db);
      await repo.placeParty('c1', 0.4, 0.5, await _load(db));
      final party = (await _load(db)).markers.single;
      for (final group in [_players, <String>[]]) {
        await repo.splitParty(
          'c1',
          from: party,
          group: group,
          playerUids: _players,
        );
      }
      expect((await _load(db)).markers, hasLength(1));
    });
  });

  testWidgets('the DM names places and puts the party on the map', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    await pumpApp(tester, firestore: db, members: _members);
    await _openMap(tester);
    expect(find.textContaining('Tippe auf den Stift'), findsOneWidget);

    // Not editing: tapping the map does nothing.
    await _tapImage(tester, 0.5, 0.5);
    expect(find.text('Neuer Ort'), findsNothing);

    await tester.tap(find.byTooltip('Karte bearbeiten'));
    await tester.pumpAndSettle();
    await _tapImage(tester, 0.25, 0.75);
    expect(find.text('Neuer Ort'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Vulkaninsel');
    await tester.pump();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    expect(find.text('Neuer Ort'), findsNothing);

    var map = await _loadIn(tester, db);
    final place = map.places.single;
    expect(place.name, 'Vulkaninsel');
    expect(place.x, closeTo(0.25, 0.01));
    expect(place.y, closeTo(0.75, 0.01));
    expect(place.hidden, isTrue);
    expect(find.text('Vulkaninsel'), findsOneWidget);

    // Drag the name somewhere else.
    await tester.drag(
      find.byKey(ValueKey('place-${place.id}')),
      const Offset(40, -30),
    );
    await tester.pumpAndSettle();
    map = await _loadIn(tester, db);
    expect(map.places.single.x, greaterThan(place.x));
    expect(map.places.single.y, lessThan(place.y));

    // Put the party down and drag the pin.
    await tester.tap(find.byTooltip('Gruppe auf die Karte setzen'));
    await tester.pumpAndSettle();
    map = await _loadIn(tester, db);
    final pin = map.markers.single;
    await tester.drag(
      find.byKey(const ValueKey('pin-party')),
      const Offset(0, 60),
    );
    await tester.pumpAndSettle();
    map = await _loadIn(tester, db);
    expect(map.markers.single.y, greaterThan(pin.y));
    expect(find.byTooltip('Zur Gruppe'), findsOneWidget);
  });

  testWidgets('players only see the names revealed to them', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.runAsync(() async {
      final repo = RegionRepository(db);
      await repo.savePlace('c1', _a);
      await repo.savePlace('c1', _b); // Undiscovered.
      await repo.placeParty('c1', 0.8, 0.7, const RegionMap());
    });
    await pumpApp(tester, isDm: false, firestore: db, members: _members);
    await _openMap(tester);
    expect(find.byTooltip('Karte bearbeiten'), findsNothing);
    expect(find.text('Vertania'), findsNothing);

    await tester.tap(find.text('Alabastia'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Bearbeiten'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Players can't move the pin.
    await tester.drag(
      find.byKey(const ValueKey('pin-party')),
      const Offset(0, 60),
    );
    await tester.pumpAndSettle();
    expect((await _loadIn(tester, db)).markers.single.y, 0.7);
  });

  testWidgets('the type chart moved to "Mehr"', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Mehr').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Typen-Tabelle'));
    await tester.pumpAndSettle();
    expect(find.text('Typen-Tabelle'), findsWidgets);
  });
}
