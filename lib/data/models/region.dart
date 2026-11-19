import 'dart:math' as math;

import 'dex_entry.dart';

/// Size of the region grid, in cells.
abstract final class RegionGrid {
  static const columns = 40;
  static const rows = 26;

  static bool contains(int x, int y) =>
      x >= 0 && y >= 0 && x < columns && y < rows;
}

enum PlaceKind {
  city,
  town,
  landmark,
  cave,
  forest,
  mountain,
  tower,
  lake;

  static PlaceKind parse(Object? v) =>
      values.where((k) => k.name == v).firstOrNull ?? PlaceKind.town;

  /// Cities and towns are drawn as blocks, the rest as icons.
  bool get isSettlement => this == city || this == town;
}

/// A city, town or landmark on the region map. An empty [audience] means
/// players don't know it yet (fog of war).
class MapPlace {
  const MapPlace({
    required this.id,
    required this.name,
    required this.x,
    required this.y,
    this.kind = PlaceKind.town,
    this.description = '',
    this.audience = const [],
  });

  final String id;
  final String name;
  final PlaceKind kind;
  final int x;
  final int y;
  final String description;
  final List<String> audience;

  bool get hidden => audience.isEmpty;

  factory MapPlace.fromJson(String id, Map<String, dynamic> json) => MapPlace(
    id: id,
    name: json['name'] as String? ?? '',
    kind: PlaceKind.parse(json['kind']),
    x: (json['x'] as num?)?.toInt() ?? 0,
    y: (json['y'] as num?)?.toInt() ?? 0,
    description: json['description'] as String? ?? '',
    audience: [...?(json['audience'] as List?)?.cast<String>()],
  );

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'kind': kind.name,
    'x': x,
    'y': y,
    'description': description.trim(),
    'audience': audience,
  };

  MapPlace copyWith({
    String? name,
    PlaceKind? kind,
    int? x,
    int? y,
    String? description,
    List<String>? audience,
  }) => MapPlace(
    id: id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    x: x ?? this.x,
    y: y ?? this.y,
    description: description ?? this.description,
    audience: audience ?? this.audience,
  );

  /// Whether [name] (e.g. an encounter's free-text place) means this place.
  bool isNamed(String name) =>
      name.trim().toLowerCase() == this.name.trim().toLowerCase();
}

/// A route between two places, drawn as an L-shaped path.
class MapRoute {
  const MapRoute({
    required this.id,
    required this.name,
    required this.fromId,
    required this.toId,
    this.horizontalFirst = true,
    this.description = '',
    this.audience = const [],
  });

  final String id;
  final String name;
  final String fromId;
  final String toId;

  /// Which way the path leaves [fromId]: sideways first, or up/down first.
  final bool horizontalFirst;
  final String description;
  final List<String> audience;

  bool get hidden => audience.isEmpty;

  bool connects(String a, String b) =>
      (fromId == a && toId == b) || (fromId == b && toId == a);

  factory MapRoute.fromJson(String id, Map<String, dynamic> json) => MapRoute(
    id: id,
    name: json['name'] as String? ?? '',
    fromId: json['from'] as String? ?? '',
    toId: json['to'] as String? ?? '',
    horizontalFirst: json['horizontalFirst'] as bool? ?? true,
    description: json['description'] as String? ?? '',
    audience: [...?(json['audience'] as List?)?.cast<String>()],
  );

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'from': fromId,
    'to': toId,
    'horizontalFirst': horizontalFirst,
    'description': description.trim(),
    'audience': audience,
  };

  MapRoute copyWith({
    String? name,
    bool? horizontalFirst,
    String? description,
    List<String>? audience,
  }) => MapRoute(
    id: id,
    name: name ?? this.name,
    fromId: fromId,
    toId: toId,
    horizontalFirst: horizontalFirst ?? this.horizontalFirst,
    description: description ?? this.description,
    audience: audience ?? this.audience,
  );
}

/// Where (part of) the party is. Its [audience] is who's in that group, and
/// players only see the group they're in.
class PartyMarker {
  const PartyMarker({
    required this.id,
    required this.placeId,
    this.audience = Audience.all,
  });

  final String id;
  final String placeId;
  final List<String> audience;

  factory PartyMarker.fromJson(String id, Map<String, dynamic> json) =>
      PartyMarker(
        id: id,
        placeId: json['placeId'] as String? ?? '',
        audience: Audience.parse(json['audience']),
      );

  Map<String, dynamic> toJson() => {'placeId': placeId, 'audience': audience};
}

/// Where everything is, without names: what the land is drawn from. Every
/// member may read it, so players see the whole region's shape while the
/// places themselves stay undiscovered.
class RegionLayout {
  RegionLayout({this.places = const [], this.routes = const []});

  factory RegionLayout.of(List<MapPlace> places, List<MapRoute> routes) =>
      RegionLayout(
        places: [for (final p in places) LayoutPlace(p.id, p.x, p.y, p.kind)],
        routes: [
          for (final r in routes)
            LayoutRoute(r.id, r.fromId, r.toId, r.horizontalFirst),
        ],
      );

  factory RegionLayout.fromJson(Map<String, dynamic>? json) => RegionLayout(
    places: [
      for (final p in (json?['places'] as List?) ?? const [])
        if (p is Map)
          LayoutPlace(
            p['id'] as String? ?? '',
            (p['x'] as num?)?.toInt() ?? 0,
            (p['y'] as num?)?.toInt() ?? 0,
            PlaceKind.parse(p['kind']),
          ),
    ],
    routes: [
      for (final r in (json?['routes'] as List?) ?? const [])
        if (r is Map)
          LayoutRoute(
            r['id'] as String? ?? '',
            r['from'] as String? ?? '',
            r['to'] as String? ?? '',
            r['horizontalFirst'] as bool? ?? true,
          ),
    ],
  );

  final List<LayoutPlace> places;
  final List<LayoutRoute> routes;

  bool get isEmpty => places.isEmpty;

  Map<String, dynamic> toJson() => {
    'places': [
      for (final p in places)
        {'id': p.id, 'x': p.x, 'y': p.y, 'kind': p.kind.name},
    ],
    'routes': [
      for (final r in routes)
        {
          'id': r.id,
          'from': r.from,
          'to': r.to,
          'horizontalFirst': r.horizontalFirst,
        },
    ],
  };

  late final Map<String, LayoutPlace> _byId = {for (final p in places) p.id: p};
  late final Set<(int, int)> _occupied = {for (final p in places) (p.x, p.y)};

  LayoutPlace? place(String id) => _byId[id];

  LayoutPlace? placeAt(int x, int y) =>
      places.where((p) => p.x == x && p.y == y).firstOrNull;

  bool occupied(int x, int y) => _occupied.contains((x, y));

  /// Every route's cells, found once per layout.
  late final Map<String, List<(int, int)>> routeCells = {
    for (final r in routes)
      if ((_byId[r.from], _byId[r.to]) case (final a?, final b?))
        r.id: findPath(
          (a.x, a.y),
          (b.x, b.y),
          blocked: _occupied,
          horizontalFirst: r.horizontalFirst,
        ),
  };

  /// The route through cell ([x], [y]), not counting its end places.
  String? routeAt(int x, int y) {
    for (final MapEntry(:key, :value) in routeCells.entries) {
      if (value.length > 2 &&
          value.sublist(1, value.length - 1).contains((x, y))) {
        return key;
      }
    }
    return null;
  }

  /// Grid bounds (left, top, right, bottom) of everything, or null.
  (int, int, int, int)? get bounds {
    final cells = [
      for (final p in places) (p.x, p.y),
      for (final c in routeCells.values) ...c,
    ];
    if (cells.isEmpty) return null;
    var (l, t) = cells.first;
    var (r, b) = cells.first;
    for (final (x, y) in cells) {
      l = math.min(l, x);
      t = math.min(t, y);
      r = math.max(r, x);
      b = math.max(b, y);
    }
    return (l, t, r, b);
  }

  /// Equal layouts draw the same land, so it's only recomputed on change.
  late final String signature = toJson().toString();

  @override
  bool operator ==(Object other) =>
      other is RegionLayout && other.signature == signature;

  @override
  int get hashCode => signature.hashCode;
}

class LayoutPlace {
  const LayoutPlace(this.id, this.x, this.y, this.kind);

  final String id;
  final int x;
  final int y;
  final PlaceKind kind;
}

class LayoutRoute {
  const LayoutRoute(this.id, this.from, this.to, this.horizontalFirst);

  final String id;
  final String from;
  final String to;
  final bool horizontalFirst;
}

/// Shortest grid path from [a] to [b] (both included) that goes around the
/// [blocked] cells (other places) and prefers few bends. [horizontalFirst]
/// breaks ties: leave sideways, or up/down.
List<(int, int)> findPath(
  (int, int) a,
  (int, int) b, {
  Set<(int, int)> blocked = const {},
  bool horizontalFirst = true,
}) {
  if (a == b) return [a];
  const dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)];
  const turn = 0.4;
  // State: cell + direction index (4 = start).
  final cost = <(int, int, int), double>{};
  final prev = <(int, int, int), (int, int, int)>{};
  final open = <(double, (int, int, int))>[];
  double h(int x, int y) => ((x - b.$1).abs() + (y - b.$2).abs()).toDouble();
  final start = (a.$1, a.$2, 4);
  cost[start] = 0;
  open.add((h(a.$1, a.$2), start));
  (int, int, int)? end;
  var guard = 0;
  while (open.isNotEmpty && guard++ < 40000) {
    // Small grids: a linear scan for the best entry is fast enough.
    var best = 0;
    for (var i = 1; i < open.length; i++) {
      if (open[i].$1 < open[best].$1) best = i;
    }
    final (_, cur) = open.removeAt(best);
    final (cx, cy, cd) = cur;
    if (cx == b.$1 && cy == b.$2) {
      end = cur;
      break;
    }
    final base = cost[cur]!;
    for (var d = 0; d < 4; d++) {
      final (dx, dy) = dirs[d];
      final nx = cx + dx, ny = cy + dy;
      if (!RegionGrid.contains(nx, ny)) continue;
      if ((nx, ny) != b && blocked.contains((nx, ny))) continue;
      var step = 1.0;
      if (cd == 4) {
        if ((d < 2) != horizontalFirst) step += 0.01;
      } else if (cd != d) {
        step += turn;
      }
      final next = (nx, ny, d);
      final c = base + step;
      if (c < (cost[next] ?? double.infinity)) {
        cost[next] = c;
        prev[next] = cur;
        open.add((c + h(nx, ny), next));
      }
    }
  }
  if (end == null) return _lPath(a, b, horizontalFirst);
  final out = <(int, int)>[];
  (int, int, int)? at = end;
  while (at != null) {
    out.add((at.$1, at.$2));
    at = prev[at];
  }
  return out.reversed.toList();
}

List<(int, int)> _lPath((int, int) a, (int, int) b, bool horizontalFirst) {
  final out = [a];
  var (x, y) = a;
  void stepX() {
    while (x != b.$1) {
      x += (b.$1 - x).sign;
      out.add((x, y));
    }
  }

  void stepY() {
    while (y != b.$2) {
      y += (b.$2 - y).sign;
      out.add((x, y));
    }
  }

  if (horizontalFirst) {
    stepX();
    stepY();
  } else {
    stepY();
    stepX();
  }
  return out;
}

/// Everything on the map the current viewer may see, plus the [layout] of
/// the whole region (for the land and the undiscovered parts).
class RegionMap {
  RegionMap({
    this.places = const [],
    this.routes = const [],
    this.markers = const [],
    RegionLayout? layout,
  }) : layout = layout ?? RegionLayout.of(places, routes);

  final List<MapPlace> places;
  final List<MapRoute> routes;
  final List<PartyMarker> markers;
  final RegionLayout layout;

  MapPlace? placeById(String id) => places.where((p) => p.id == id).firstOrNull;

  MapPlace? placeAt(int x, int y) =>
      places.where((p) => p.x == x && p.y == y).firstOrNull;

  /// The grid cells a route covers, or empty if an end is unknown.
  List<(int, int)> routeCells(MapRoute r) {
    if (layout.routeCells[r.id] case final cells?) return cells;
    final a = placeById(r.fromId);
    final b = placeById(r.toId);
    if (a == null || b == null) return const [];
    return findPath((a.x, a.y), (b.x, b.y), horizontalFirst: r.horizontalFirst);
  }

  /// The visible route through cell ([x], [y]) that isn't a place.
  MapRoute? routeAt(int x, int y) {
    for (final r in routes) {
      final cells = routeCells(r);
      if (cells.length > 2 &&
          cells.sublist(1, cells.length - 1).contains((x, y))) {
        return r;
      }
    }
    return null;
  }

  /// Placeholder names for quick building: "Dorf 3", "Route 7" …
  static String nextName(String base, Iterable<String> taken) {
    final re = RegExp('^${RegExp.escape(base)} (\\d+)\$');
    var n = 0;
    for (final t in taken) {
      final m = re.firstMatch(t.trim());
      if (m != null) n = math.max(n, int.parse(m.group(1)!));
    }
    return '$base ${n + 1}';
  }
}

/// Audience helpers for map items, where empty means "nobody yet".
abstract final class MapAudience {
  static List<String> union(List<String> a, List<String> b) {
    if (Audience.isEveryone(a) || Audience.isEveryone(b)) return Audience.all;
    return {...a, ...b}.toList()..sort();
  }

  /// Who sees both: e.g. a route between two places.
  static List<String> intersect(List<String> a, List<String> b) {
    if (Audience.isEveryone(a)) return b;
    if (Audience.isEveryone(b)) return a;
    return [
      for (final x in a)
        if (b.contains(x)) x,
    ]..sort();
  }

  static bool covers(List<String> a, List<String> b) =>
      Audience.isEveryone(a) ||
      (!Audience.isEveryone(b) && b.every(a.contains));
}
