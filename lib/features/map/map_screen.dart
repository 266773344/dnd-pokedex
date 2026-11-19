import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/firebase/firebase_setup.dart';
import '../../core/session.dart';
import '../../data/models/campaign.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/region.dart';
import '../../data/repositories/region_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'place_sheet.dart';
import 'region_painter.dart';

/// Size of one grid cell before zooming.
const double mapCell = 48;

/// What the next tap on the map does (DM editing).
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

/// Short initials for a party marker, e.g. "A" or "AM"; empty for everyone.
String markerInitials(PartyMarker m, List<Member> players) {
  if (Audience.isEveryone(m.audience)) return '';
  return [
    for (final p in players)
      if (m.audience.contains(p.uid) && p.displayName.isNotEmpty)
        p.displayName.characters.first.toUpperCase(),
  ].take(3).join();
}

/// The region map in a classic handheld style.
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
  MapPick? _pick;
  String? _selectedPlace;
  String? _selectedRoute;

  static const _canvas = Size(
    RegionGrid.columns * mapCell,
    RegionGrid.rows * mapCell,
  );

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  /// Shows the whole region the first time (and when the window resizes).
  /// Zooms to the known part of the region: once when it loads, when the
  /// window resizes, on request ([force]), and for players whenever they
  /// discover more (the DM keeps their view while editing).
  void _fit(Size viewport, RegionMap map, {bool force = false}) {
    final key = (
      viewport,
      ref.read(isDmProvider) ? (map.places.isEmpty ? 0 : 1) : map.places.length,
    );
    if (!force && _fittedTo == key) return;
    _fittedTo = key;
    _viewport = viewport;
    var area = Offset.zero & _canvas;
    final land = map.land();
    if (land.isNotEmpty) {
      final xs = [for (final (x, _) in land) x];
      final ys = [for (final (_, y) in land) y];
      final c = Rect.fromLTRB(
        xs.reduce(math.min).toDouble(),
        ys.reduce(math.min).toDouble(),
        xs.reduce(math.max) + 1.0,
        ys.reduce(math.max) + 1.0,
      ).center;
      // At least 8 × 6 cells, so a lone town isn't blown up.
      final w = math.max(xs.reduce(math.max) - xs.reduce(math.min) + 3, 8);
      final h = math.max(ys.reduce(math.max) - ys.reduce(math.min) + 3, 6);
      area = Rect.fromCenter(
        center: c * mapCell,
        width: w * mapCell,
        height: h * mapCell,
      );
    }
    final scale = math
        .min(viewport.width / area.width, viewport.height / area.height)
        .clamp(0.2, 2.5);
    final dx = viewport.width / 2 - area.center.dx * scale;
    final dy = viewport.height / 2 - area.center.dy * scale;
    _transform.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _onTap(Offset local, RegionMap map) async {
    final x = (local.dx / mapCell).floor();
    final y = (local.dy / mapCell).floor();
    if (!RegionGrid.contains(x, y)) return;
    final l = AppLocalizations.of(context);
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null) return;
    final repo = ref.read(regionRepositoryProvider);
    final place = map.placeAt(x, y);

    switch (_pick) {
      case MovePlacePick(:final placeId):
        setState(() => _pick = null);
        if (place != null) return _snack(l.mapCellTaken);
        final moving = map.placeById(placeId);
        if (moving != null) {
          await repo.savePlace(cid, moving.copyWith(x: x, y: y));
        }
        return;
      case BuildRoutePick(:final fromId):
        if (place == null || place.id == fromId) return;
        setState(() => _pick = null);
        final from = map.placeById(fromId);
        if (from == null) return;
        if (map.routes.any((r) => r.connects(fromId, place.id))) {
          return _snack(l.mapRouteExists);
        }
        final both =
            Audience.isEveryone(from.audience) &&
            Audience.isEveryone(place.audience);
        await showRouteEditor(
          context,
          MapRoute(
            id: '',
            name: '',
            fromId: fromId,
            toId: place.id,
            audience: both ? Audience.all : const [],
          ),
        );
        return;
      case null:
        break;
    }
    if (!mounted) return;

    if (place != null) {
      setState(() => _selectedPlace = place.id);
      await showPlaceSheet(context, place.id, onPick: _startPick);
      if (mounted) setState(() => _selectedPlace = null);
      return;
    }
    if (map.routeAt(x, y) case final route?) {
      setState(() => _selectedRoute = route.id);
      await showRouteSheet(context, route.id);
      if (mounted) setState(() => _selectedRoute = null);
      return;
    }
    if (_editing && ref.read(isDmProvider) && mounted) {
      await showPlaceEditor(context, MapPlace(id: '', name: '', x: x, y: y));
    }
  }

  void _startPick(MapPick pick) => setState(() {
    _pick = pick;
    _editing = true;
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isDm = ref.watch(isDmProvider);
    final region = ref.watch(regionMapProvider);
    final players = ref.watch(playersProvider);
    final uid = ref.watch(authUidProvider).value;
    final palette = RegionPalette.of(context);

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
                  return ColoredBox(
                    color: palette.sea,
                    child: InteractiveViewer(
                      transformationController: _transform,
                      constrained: false,
                      minScale: 0.2,
                      maxScale: 4,
                      boundaryMargin: const EdgeInsets.all(200),
                      child: GestureDetector(
                        onTapUp: (d) => _onTap(d.localPosition, map),
                        child: CustomPaint(
                          size: _canvas,
                          painter: RegionPainter(
                            map: map,
                            palette: palette,
                            cell: mapCell,
                            selectedPlaceId: _selectedPlace,
                            selectedRouteId: _selectedRoute,
                            showNames: _names,
                            showGrid: _editing,
                            textDirection: Directionality.of(context),
                            markerLabels: {
                              for (final m in map.markers)
                                m.id: markerInitials(m, players),
                            },
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_hint(l, map, isDm, uid) case final hint?)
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
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  String? _hint(AppLocalizations l, RegionMap map, bool isDm, String? uid) {
    return switch (_pick) {
      MovePlacePick() => l.mapPickMove,
      BuildRoutePick() => l.mapPickRoute,
      null when isDm && _editing => l.mapEditHint,
      null when isDm && map.places.isEmpty => l.mapEmptyDm,
      null when !isDm && map.places.isEmpty => l.mapEmpty,
      _ => null,
    };
  }
}
