import 'dart:math' as math;

import 'dex_entry.dart';

/// Size of the region grid, in cells.
abstract final class RegionGrid {
  static const columns = 32;
  static const rows = 20;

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

  /// Grid cells from [from] to [to], both included, bending once.
  static List<(int, int)> cells(
    MapPlace from,
    MapPlace to, {
    bool horizontalFirst = true,
  }) {
    final out = <(int, int)>[];
    var (x, y) = (from.x, from.y);
    out.add((x, y));
    void stepX() {
      while (x != to.x) {
        x += (to.x - x).sign;
        out.add((x, y));
      }
    }

    void stepY() {
      while (y != to.y) {
        y += (to.y - y).sign;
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

/// Everything on the map the current viewer may see.
class RegionMap {
  const RegionMap({
    this.places = const [],
    this.routes = const [],
    this.markers = const [],
  });

  final List<MapPlace> places;
  final List<MapRoute> routes;
  final List<PartyMarker> markers;

  MapPlace? placeById(String id) => places.where((p) => p.id == id).firstOrNull;

  MapPlace? placeAt(int x, int y) =>
      places.where((p) => p.x == x && p.y == y).firstOrNull;

  /// The grid cells a route covers, or empty if an end is unknown.
  List<(int, int)> routeCells(MapRoute r) {
    final a = placeById(r.fromId);
    final b = placeById(r.toId);
    if (a == null || b == null) return const [];
    return MapRoute.cells(a, b, horizontalFirst: r.horizontalFirst);
  }

  /// The route passing through cell ([x], [y]) that isn't a place.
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

  /// Land cells: everything within [margin] cells of a place or route.
  Set<(int, int)> land({int margin = 1}) {
    final core = <(int, int)>{
      for (final p in places) (p.x, p.y),
      for (final r in routes) ...routeCells(r),
    };
    return {
      for (final (cx, cy) in core)
        for (var dx = -margin; dx <= margin; dx++)
          for (var dy = -margin; dy <= margin; dy++)
            if (RegionGrid.contains(cx + dx, cy + dy) &&
                math.max(dx.abs(), dy.abs()) <= margin)
              (cx + dx, cy + dy),
    };
  }
}

/// Audience helpers for map items, where empty means "nobody yet".
abstract final class MapAudience {
  static List<String> union(List<String> a, List<String> b) {
    if (Audience.isEveryone(a) || Audience.isEveryone(b)) return Audience.all;
    return {...a, ...b}.toList()..sort();
  }

  static bool covers(List<String> a, List<String> b) =>
      Audience.isEveryone(a) ||
      (!Audience.isEveryone(b) && b.every(a.contains));
}
