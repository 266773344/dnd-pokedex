import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/data/models/campaign.dart';
import 'package:pokedex/data/models/dex_entry.dart';
import 'package:pokedex/data/models/region.dart';
import 'package:pokedex/data/repositories/region_repository.dart';
import 'package:pokedex/features/map/map_screen.dart';
import 'package:pokedex/features/map/region_painter.dart';

import 'helpers.dart';

const _members = [
  Member(uid: 'dm', displayName: 'Oak'),
  Member(uid: 'player', displayName: 'Ash'),
  Member(uid: 'p2', displayName: 'Misty'),
];
const _players = ['player', 'p2'];

const _a = MapPlace(id: 'a', name: 'Alabastia', x: 2, y: 2, audience: ['all']);
const _b = MapPlace(id: 'b', name: 'Vertania', x: 6, y: 5);

Future<RegionMap> _load(FakeFirebaseFirestore db) async {
  final repo = RegionRepository(db);
  return RegionMap(
    places: await repo.watchPlaces('c1').first,
    routes: await repo.watchRoutes('c1').first,
    markers: await repo.watchMarkers('c1').first,
  );
}

/// Taps the map at grid cell ([x], [y]).
Future<void> _tapCell(WidgetTester tester, int x, int y) async {
  final paint = find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is RegionPainter,
  );
  final box = tester.renderObject<RenderBox>(paint);
  await tester.tapAt(
    box.localToGlobal(Offset((x + 0.5) * mapCell, (y + 0.5) * mapCell)),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('model', () {
    test('routes find a path with few bends and avoid other places', () {
      final straight = findPath((2, 2), (6, 2));
      expect(straight, [(2, 2), (3, 2), (4, 2), (5, 2), (6, 2)]);

      final bend = findPath((2, 2), (6, 5));
      expect(bend.first, (2, 2));
      expect(bend.last, (6, 5));
      expect(bend.length, 8); // Shortest.
      var turns = 0;
      for (var i = 2; i < bend.length; i++) {
        final d1 = (
          bend[i - 1].$1 - bend[i - 2].$1,
          bend[i - 1].$2 - bend[i - 2].$2,
        );
        final d2 = (bend[i].$1 - bend[i - 1].$1, bend[i].$2 - bend[i - 1].$2);
        if (d1 != d2) turns++;
      }
      expect(turns, 1);
      expect(findPath((2, 2), (6, 5), horizontalFirst: false)[1], (2, 3));

      // A town in the way is walked around.
      final around = findPath((2, 2), (6, 2), blocked: {(4, 2)});
      expect(around, isNot(contains((4, 2))));
      expect(around.last, (6, 2));
    });

    test('the layout finds places and routes by cell', () {
      final map = RegionMap(
        places: [_a, _b],
        routes: [
          const MapRoute(id: 'r', name: 'Route 1', fromId: 'a', toId: 'b'),
        ],
      );
      expect(map.placeAt(6, 5)?.id, 'b');
      final mid = map.routeCells(map.routes.single)[3];
      expect(map.routeAt(mid.$1, mid.$2)?.id, 'r');
      expect(map.routeAt(2, 2), isNull); // That's the place itself.
      expect(map.layout.bounds, (2, 2, 6, 5));
      final copy = RegionLayout.fromJson(map.layout.toJson());
      expect(copy, map.layout);
    });

    test('placeholder names count up', () {
      expect(RegionMap.nextName('Dorf', const []), 'Dorf 1');
      expect(
        RegionMap.nextName('Dorf', const ['Dorf 1', 'Dorf 4', 'Stadt 9']),
        'Dorf 5',
      );
      expect(
        RegionMap.nextName('Route', const ['Route 2', 'Routenplan']),
        'Route 3',
      );
    });

    test('json round trip; places start undiscovered', () {
      final p = MapPlace.fromJson('b', _b.toJson());
      expect(p.name, 'Vertania');
      expect(p.hidden, isTrue);
      expect(PlaceKind.parse('cave'), PlaceKind.cave);
      expect(PlaceKind.parse('nonsense'), PlaceKind.town);
    });
  });

  group('moving the party', () {
    test('moves everyone and reveals the place and route', () async {
      final db = FakeFirebaseFirestore();
      final repo = RegionRepository(db);
      await repo.savePlace('c1', _a);
      await repo.savePlace('c1', _b);
      await repo.saveRoute(
        'c1',
        const MapRoute(id: 'r', name: 'Route 1', fromId: 'a', toId: 'b'),
      );
      await repo.moveParty(
        'c1',
        placeId: 'a',
        group: Audience.all,
        playerUids: _players,
        map: await _load(db),
      );
      await repo.moveParty(
        'c1',
        placeId: 'b',
        group: Audience.all,
        playerUids: _players,
        map: await _load(db),
      );
      final map = await _load(db);
      expect(map.markers.single.placeId, 'b');
      expect(map.markers.single.audience, Audience.all);
      expect(map.placeById('b')!.audience, Audience.all);
      expect(map.routes.single.audience, Audience.all);
    });

    test('splits off some players and merges them back', () async {
      final db = FakeFirebaseFirestore();
      final repo = RegionRepository(db);
      await repo.savePlace('c1', _a);
      await repo.savePlace('c1', _b);
      Future<void> move(String place, List<String> group) async =>
          repo.moveParty(
            'c1',
            placeId: place,
            group: group,
            playerUids: _players,
            map: await _load(db),
          );

      await move('a', Audience.all);
      await move('b', ['p2']);
      var map = await _load(db);
      final at = {for (final m in map.markers) m.placeId: m.audience};
      expect(at, {
        'a': ['player'],
        'b': ['p2'],
      });
      // Only Misty discovered Vertania.
      expect(map.placeById('b')!.audience, ['p2']);

      // Players only get their own group's marker.
      final ash = await repo.watchMarkers('c1', playerUid: 'player').first;
      expect(ash.single.placeId, 'a');

      await move('b', ['player']);
      map = await _load(db);
      expect(map.markers.single.audience, Audience.all);
      expect(map.markers.single.placeId, 'b');
      expect(map.placeById('b')!.audience, ['p2', 'player']);
    });

    test('revealing a place reveals routes to places already known', () async {
      final db = FakeFirebaseFirestore();
      final repo = RegionRepository(db);
      await repo.savePlace('c1', _a); // Known to everyone.
      await repo.savePlace('c1', _b);
      const c = MapPlace(id: 'c', name: 'Marmoria', x: 12, y: 5);
      await repo.savePlace('c1', c);
      await repo.saveRoute(
        'c1',
        const MapRoute(id: 'ab', name: '', fromId: 'a', toId: 'b'),
      );
      await repo.saveRoute(
        'c1',
        const MapRoute(id: 'bc', name: '', fromId: 'b', toId: 'c'),
      );
      await repo.setPlaceAudience('c1', _b, ['p2'], await _load(db));
      final map = await _load(db);
      final routes = {for (final r in map.routes) r.id: r.audience};
      expect(routes, {
        'ab': ['p2'],
        'bc': <String>[], // Marmoria is still unknown.
      });
    });

    test('deleting a place removes its routes and markers', () async {
      final db = FakeFirebaseFirestore();
      final repo = RegionRepository(db);
      await repo.savePlace('c1', _a);
      await repo.savePlace('c1', _b);
      await repo.saveRoute(
        'c1',
        const MapRoute(id: '', name: '', fromId: 'a', toId: 'b'),
      );
      await repo.moveParty(
        'c1',
        placeId: 'b',
        group: Audience.all,
        playerUids: _players,
        map: await _load(db),
      );
      await repo.deletePlace('c1', 'b', await _load(db));
      final map = await _load(db);
      expect(map.places.map((p) => p.id), ['a']);
      expect(map.routes, isEmpty);
      expect(map.markers, isEmpty);
    });
  });

  testWidgets('the DM builds the map', (tester) async {
    final db = FakeFirebaseFirestore();
    await pumpApp(tester, firestore: db, members: _members);
    await tester.tap(find.text('Karte').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Noch leer'), findsOneWidget);

    await tester.tap(find.byTooltip('Karte bearbeiten'));
    await tester.pumpAndSettle();
    // Quick building: tap squares, names come later.
    await _tapCell(tester, 4, 3);
    await tester.tap(find.text('Stadt'));
    await tester.pump();
    await _tapCell(tester, 7, 3);
    var map = (await tester.runAsync(() => _load(db)))!;
    expect(
      {for (final p in map.places) p.name: (p.x, p.y, p.kind)},
      {'Dorf 1': (4, 3, PlaceKind.town), 'Stadt 1': (7, 3, PlaceKind.city)},
    );
    expect(map.places.every((p) => p.hidden), isTrue);

    // Select the city, then tap the town: a route between them.
    await _tapCell(tester, 7, 3);
    await _tapCell(tester, 4, 3);
    map = (await tester.runAsync(() => _load(db)))!;
    expect(map.routes.single.name, 'Route 1');
    final place = map.placeAt(4, 3)!;

    // Tapping the selected town again opens its details.
    await _tapCell(tester, 4, 3);
    expect(find.text('Gruppe hierher'), findsOneWidget);
    await tester.tap(find.text('Gruppe hierher'));
    await tester.pumpAndSettle();
    map = (await tester.runAsync(() => _load(db)))!;
    expect(map.markers.single.placeId, place.id);
    expect(map.placeById(place.id)!.audience, Audience.all);
  });

  testWidgets('players only see what was revealed to them', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.runAsync(() async {
      final repo = RegionRepository(db);
      await repo.savePlace('c1', _a);
      await repo.savePlace('c1', _b); // Undiscovered.
      await repo.saveLayout('c1', RegionLayout.of(const [_a, _b], const []));
    });
    await pumpApp(tester, isDm: false, firestore: db, members: _members);
    await tester.tap(find.text('Karte').last);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Karte bearbeiten'), findsNothing);

    await _tapCell(tester, 6, 5);
    expect(find.text('Vertania'), findsNothing);
    expect(find.text('Noch unerforscht.'), findsOneWidget);
    await _tapCell(tester, 2, 2);
    expect(find.text('Alabastia'), findsOneWidget);
    expect(find.text('Gruppe hierher'), findsNothing);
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
