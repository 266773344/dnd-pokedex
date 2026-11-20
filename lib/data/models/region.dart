import 'dex_entry.dart';

/// Positions on the region image are fractions of its width and height
/// (0–1), so they stay put however the image is shown.
double _fraction(Object? v) => ((v as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.0);

/// A named spot on the region image. An empty [audience] means players
/// haven't discovered it yet.
class MapPlace {
  const MapPlace({
    required this.id,
    required this.name,
    required this.x,
    required this.y,
    this.description = '',
    this.audience = const [],
  });

  final String id;
  final String name;
  final double x;
  final double y;
  final String description;
  final List<String> audience;

  bool get hidden => audience.isEmpty;

  factory MapPlace.fromJson(String id, Map<String, dynamic> json) => MapPlace(
    id: id,
    name: json['name'] as String? ?? '',
    x: _fraction(json['x']),
    y: _fraction(json['y']),
    description: json['description'] as String? ?? '',
    audience: [...?(json['audience'] as List?)?.cast<String>()],
  );

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'x': x.clamp(0.0, 1.0),
    'y': y.clamp(0.0, 1.0),
    'description': description.trim(),
    'audience': audience,
  };

  MapPlace copyWith({
    String? name,
    double? x,
    double? y,
    String? description,
    List<String>? audience,
  }) => MapPlace(
    id: id,
    name: name ?? this.name,
    x: x ?? this.x,
    y: y ?? this.y,
    description: description ?? this.description,
    audience: audience ?? this.audience,
  );

  /// Whether [name] (e.g. an encounter's free-text place) means this place.
  bool isNamed(String name) =>
      name.trim().toLowerCase() == this.name.trim().toLowerCase();
}

/// Where (part of) the party is. Its [audience] is who's in that group, and
/// players only see the group they're in.
class PartyMarker {
  const PartyMarker({
    required this.id,
    required this.x,
    required this.y,
    this.audience = Audience.all,
  });

  final String id;
  final double x;
  final double y;
  final List<String> audience;

  factory PartyMarker.fromJson(String id, Map<String, dynamic> json) =>
      PartyMarker(
        id: id,
        x: _fraction(json['x']),
        y: _fraction(json['y']),
        audience: Audience.parse(json['audience']),
      );

  Map<String, dynamic> toJson() => {
    'x': x.clamp(0.0, 1.0),
    'y': y.clamp(0.0, 1.0),
    'audience': audience,
  };

  /// The players in this group.
  List<String> members(List<String> playerUids) =>
      Audience.isEveryone(audience) ? playerUids : audience;
}

/// Everything on the map the current viewer may see.
class RegionMap {
  const RegionMap({this.places = const [], this.markers = const []});

  final List<MapPlace> places;
  final List<PartyMarker> markers;

  MapPlace? placeById(String id) => places.where((p) => p.id == id).firstOrNull;

  PartyMarker? markerById(String id) =>
      markers.where((m) => m.id == id).firstOrNull;
}
