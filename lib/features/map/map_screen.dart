import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../data/models/campaign.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/region.dart';
import '../../data/repositories/region_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'place_sheet.dart';
import 'region_painter.dart';
import 'region_terrain.dart';

/// Size of one grid cell before zooming.
const double mapCell = 48;

/// What the next tap on the map does (started from a place's sheet).
sealed class MapPick {
  const MapPick();
}

class MovePlacePick extends MapPick {
  const MovePlacePick(this.placeId);
  final String placeId;
}

class BuildRoutePick extends MapPick {
  const BuildRoutePick(this.fromId);
  final String fromId;
}

/// The icon in a party marker's pin: the player's own when the group is a
/// single player, a Poké Ball for a group.
IconData markerIcon(PartyMarker m, List<Member> players) {
  final uids = Audience.isEveryone(m.audience)
      ? [for (final p in players) p.uid]
      : m.audience;
  if (uids.length == 1) {
    final p = players.where((p) => p.uid == uids.single).firstOrNull;
    if (p != null) return p.icon.icon;
  }
  return Icons.catching_pokemon;
}

/// The region map: a landmass drawn around the DM's places and routes.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _transform = TransformationController();
  (Size, int)? _fittedTo;
  Size? _viewport;
  var _editing = false;
  var _names = true;
  var _stamp = PlaceKind.town;
  MapPick? _pick;
  String? _selectedPlace;
  String? _selectedRoute;
  (String, int, int)? _drag;
  RegionTerrain? _terrain;

  static const _canvas = Size(
    RegionGrid.columns * mapCell,
    RegionGrid.rows * mapCell,
  );

  @override
  void dispose() {
    _transform.dispose();
    _terrain?.picture.dispose();
    super.dispose();
  }

  RegionTerrain _terrainFor(RegionLayout layout, TerrainPalette palette) {
    final t = _terrain;
    if (t != null && t.layout == layout && t.palette == palette) return t;
    t?.picture.dispose();
    return _terrain = RegionTerrain(layout, cell: mapCell, palette: palette);
  }

  /// Zooms to the known part of the region: once when it loads, when the
  /// window resizes, on request ([force]), and for players whenever they
  /// discover more (the DM keeps their view while editing).
  void _fit(Size viewport, RegionMap map, {bool force = false}) {
    final isDm = ref.read(isDmProvider);
    final key = (
      viewport,
      isDm ? (map.layout.isEmpty ? 0 : 1) : map.places.length,
    );
    if (!force && _fittedTo == key) return;
    _fittedTo = key;
    _viewport = viewport;

    // Players: what they know (or the whole island while they know
    // nothing); the DM: everything.
    final cells = [
      if (!isDm)
        for (final p in map.places) (p.x, p.y),
    ];
    final bounds = cells.isEmpty
        ? map.layout.bounds
        : (
            cells.map((c) => c.$1).reduce(math.min),
            cells.map((c) => c.$2).reduce(math.min),
            cells.map((c) => c.$1).reduce(math.max),
            cells.map((c) => c.$2).reduce(math.max),
          );
    var area = Offset.zero & _canvas;
    if (bounds case (final l, final t, final r, final b)) {
      // At least 10 × 8 cells, so a lone town isn't blown up.
      final w = math.max(r - l + 4, 10) * mapCell;
      final h = math.max(b - t + 4, 8) * mapCell;
      area = Rect.fromCenter(
        center: Offset((l + r + 1) / 2, (t + b + 1) / 2) * mapCell,
        width: w,
        height: h,
      );
    }
    final scale = math
        .min(viewport.width / area.width, viewport.height / area.height)
        .clamp(0.15, 2.5);
    final dx = viewport.width / 2 - area.center.dx * scale;
    final dy = viewport.height / 2 - area.center.dy * scale;
    _transform.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  (int, int)? _cellAt(Offset local) {
    final x = (local.dx / mapCell).floor();
    final y = (local.dy / mapCell).floor();
    return RegionGrid.contains(x, y) ? (x, y) : null;
  }

  Iterable<String> _allNames(RegionMap map) => [
    for (final p in map.places) p.name,
    for (final r in map.routes) r.name,
  ];

  /// Quick building: a new place of the chosen kind with a placeholder name.
  Future<void> _addPlace(String cid, RegionMap map, int x, int y) async {
    final l = AppLocalizations.of(context);
    final name = RegionMap.nextName(placeKindLabel(l, _stamp), _allNames(map));
    await ref
        .read(regionRepositoryProvider)
        .savePlace(cid, MapPlace(id: '', name: name, x: x, y: y, kind: _stamp));
  }

  Future<void> _addRoute(String cid, RegionMap map, MapPlace a, MapPlace b) {
    final l = AppLocalizations.of(context);
    if (map.routes.any((r) => r.connects(a.id, b.id))) {
      _snack(l.mapRouteExists);
      return Future.value();
    }
    return ref
        .read(regionRepositoryProvider)
        .saveRoute(
          cid,
          MapRoute(
            id: '',
            name: RegionMap.nextName(l.mapRoute, _allNames(map)),
            fromId: a.id,
            toId: b.id,
            audience: MapAudience.intersect(a.audience, b.audience),
          ),
        );
  }

  Future<void> _onTap(Offset local, RegionMap map) async {
    final at = _cellAt(local);
    if (at == null) return;
    final (x, y) = at;
    final l = AppLocalizations.of(context);
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null) return;
    final isDm = ref.read(isDmProvider);
    final repo = ref.read(regionRepositoryProvider);
    final place = map.placeAt(x, y);

    switch (_pick) {
      case MovePlacePick(:final placeId):
        setState(() => _pick = null);
        if (map.layout.occupied(x, y)) return _snack(l.mapCellTaken);
        if (map.placeById(placeId) case final moving?) {
          await repo.savePlace(cid, moving.copyWith(x: x, y: y));
        }
        return;
      case BuildRoutePick(:final fromId):
        if (place == null || place.id == fromId) return;
        setState(() => _pick = null);
        if (map.placeById(fromId) case final from?) {
          await _addRoute(cid, map, from, place);
        }
        return;
      case null:
        break;
    }
    if (!mounted) return;

    if (_editing && isDm) {
      final selected = _selectedPlace == null
          ? null
          : map.placeById(_selectedPlace!);
      if (place != null) {
        if (selected == null) {
          setState(() => _selectedPlace = place.id);
        } else if (selected.id == place.id) {
          await _openPlace(place);
        } else {
          await _addRoute(cid, map, selected, place);
          if (mounted) setState(() => _selectedPlace = place.id);
        }
        return;
      }
      if (map.routeAt(x, y) case final route?) return _openRoute(route);
      if (selected != null) {
        setState(() => _selectedPlace = null);
      } else {
        await _addPlace(cid, map, x, y);
      }
      return;
    }

    if (place != null) return _openPlace(place);
    if (map.routeAt(x, y) case final route?) return _openRoute(route);
    if (map.layout.placeAt(x, y) != null || map.layout.routeAt(x, y) != null) {
      _snack(l.mapUndiscovered);
    }
  }

  Future<void> _openPlace(MapPlace place) async {
    setState(() => _selectedPlace = place.id);
    await showPlaceSheet(context, place.id, onPick: _startPick);
    if (mounted) setState(() => _selectedPlace = null);
  }

  Future<void> _openRoute(MapRoute route) async {
    setState(() => _selectedRoute = route.id);
    await showRouteSheet(context, route.id);
    if (mounted) setState(() => _selectedRoute = null);
  }

  void _startPick(MapPick pick) => setState(() {
    _pick = pick;
    _editing = true;
  });

  // Long-press and drag a place to move it (DM editing).
  void _dragStart(Offset local, RegionMap map) {
    final at = _cellAt(local);
    if (at == null) return;
    final place = map.placeAt(at.$1, at.$2);
    if (place == null) return;
    HapticFeedback.selectionClick();
    setState(() => _drag = (place.id, place.x, place.y));
  }

  void _dragUpdate(Offset local) {
    final drag = _drag;
    final at = _cellAt(local);
    if (drag == null || at == null || (drag.$2, drag.$3) == at) return;
    setState(() => _drag = (drag.$1, at.$1, at.$2));
  }

  Future<void> _dragEnd(RegionMap map) async {
    final drag = _drag;
    setState(() => _drag = null);
    final cid = ref.read(currentCampaignIdProvider);
    if (drag == null || cid == null) return;
    final (id, x, y) = drag;
    final place = map.placeById(id);
    if (place == null || (place.x, place.y) == (x, y)) return;
    if (map.layout.occupied(x, y)) {
      return _snack(AppLocalizations.of(context).mapCellTaken);
    }
    await ref
        .read(regionRepositoryProvider)
        .savePlace(cid, place.copyWith(x: x, y: y));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isDm = ref.watch(isDmProvider);
    final region = ref.watch(regionMapProvider);
    final players = ref.watch(playersProvider);
    final palette = RegionPalette.of(context);
    final editing = _editing && isDm;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.navMap),
        actions: [
          IconButton(
            tooltip: l.mapFit,
            onPressed: switch (region.value) {
              final map? => () {
                if (_viewport case final size?) {
                  setState(() => _fit(size, map, force: true));
                }
              },
              null => null,
            },
            icon: const Icon(Icons.fit_screen_outlined),
          ),
          IconButton(
            tooltip: l.mapNames,
            isSelected: _names,
            onPressed: () => setState(() => _names = !_names),
            icon: const Icon(Icons.label_off_outlined),
            selectedIcon: const Icon(Icons.label_outline),
          ),
          if (isDm)
            IconButton(
              tooltip: l.mapEdit,
              isSelected: _editing,
              onPressed: () => setState(() {
                _editing = !_editing;
                _pick = null;
                _selectedPlace = null;
              }),
              icon: const Icon(Icons.edit_outlined),
              selectedIcon: const Icon(Icons.edit_off_outlined),
            ),
        ],
      ),
      body: switch (region) {
        AsyncError(:final error) => Center(
          child: Text(l.errorGeneric('$error')),
        ),
        AsyncData(value: final map) => Stack(
          children: [
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, box) {
                  _fit(box.biggest, map);
                  final terrain = _terrainFor(map.layout, palette.terrain);
                  return ColoredBox(
                    color: palette.terrain.deepSea,
                    child: InteractiveViewer(
                      transformationController: _transform,
                      constrained: false,
                      minScale: 0.15,
                      maxScale: 4,
                      boundaryMargin: const EdgeInsets.all(300),
                      child: GestureDetector(
                        onTapUp: (d) => _onTap(d.localPosition, map),
                        onLongPressStart: editing
                            ? (d) => _dragStart(d.localPosition, map)
                            : null,
                        onLongPressMoveUpdate: editing
                            ? (d) => _dragUpdate(d.localPosition)
                            : null,
                        onLongPressEnd: editing ? (_) => _dragEnd(map) : null,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            size: _canvas,
                            painter: RegionPainter(
                              map: map,
                              terrain: terrain.picture,
                              palette: palette,
                              cell: mapCell,
                              isDm: isDm,
                              selectedPlaceId: _selectedPlace,
                              selectedRouteId: _selectedRoute,
                              dragging: _drag,
                              showNames: _names,
                              showGrid: editing,
                              textDirection: Directionality.of(context),
                              markerIcons: {
                                for (final m in map.markers)
                                  m.id: markerIcon(m, players),
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_hint(l, map, isDm) case final hint?)
              Positioned(
                left: 12,
                right: 12,
                top: 12,
                child: Center(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: Text(hint)),
                          if (_pick != null)
                            TextButton(
                              onPressed: () => setState(() => _pick = null),
                              child: Text(l.cancel),
                            )
                          else
                            const SizedBox(width: 8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (editing)
              Positioned(
                left: 0,
                right: 0,
                bottom: 12,
                child: Center(
                  child: Card(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        children: [
                          for (final k in PlaceKind.values)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: ChoiceChip(
                                avatar: Icon(placeIcon(k), size: 18),
                                showCheckmark: false,
                                label: Text(placeKindLabel(l, k)),
                                selected: _stamp == k,
                                onSelected: (_) => setState(() => _stamp = k),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  String? _hint(AppLocalizations l, RegionMap map, bool isDm) {
    return switch (_pick) {
      MovePlacePick() => l.mapPickMove,
      BuildRoutePick() => l.mapPickRoute,
      null when isDm && _editing && _selectedPlace != null => l.mapSelectedHint,
      null when isDm && _editing => l.mapEditHint,
      null when isDm && map.layout.isEmpty => l.mapEmptyDm,
      null when !isDm && map.layout.isEmpty => l.mapEmpty,
      _ => null,
    };
  }
}
