import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../data/models/region.dart';
import 'region_terrain.dart';

/// Colours of what's drawn on top of the land.
class RegionPalette {
  const RegionPalette({
    required this.terrain,
    required this.path,
    required this.pathEdge,
    required this.city,
    required this.town,
    required this.spot,
    required this.roof,
    required this.ghost,
    required this.haze,
    required this.highlight,
    required this.party,
  });

  factory RegionPalette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final party = Theme.of(context).colorScheme.primary;
    return dark
        ? RegionPalette(
            terrain: TerrainPalette.dark,
            path: const Color(0xFFC9934A),
            pathEdge: const Color(0xFF8A6330),
            city: const Color(0xFFC8463A),
            town: const Color(0xFF3F78B8),
            spot: const Color(0xFF3FA39A),
            roof: const Color(0xFFF2E8D5),
            ghost: const Color(0xFF8A8A80),
            haze: const Color(0xFF9AA3AD),
            highlight: const Color(0xFFFFE066),
            party: party,
          )
        : RegionPalette(
            terrain: TerrainPalette.light,
            path: const Color(0xFFF6B957),
            pathEdge: const Color(0xFFD9913A),
            city: const Color(0xFFE0483E),
            town: const Color(0xFF3B78D0),
            spot: const Color(0xFF4CC2B0),
            roof: const Color(0xFFFFF8E6),
            ghost: const Color(0xFFB8B8AE),
            haze: const Color(0xFFF4F6F8),
            highlight: const Color(0xFFFFD43B),
            party: party,
          );
  }

  final TerrainPalette terrain;
  final Color path,
      pathEdge,
      city,
      town,
      spot,
      roof,
      ghost,
      haze,
      highlight,
      party;
}

IconData placeIcon(PlaceKind k) => switch (k) {
  PlaceKind.city => Icons.location_city,
  PlaceKind.town => Icons.house_outlined,
  PlaceKind.landmark => Icons.flag_outlined,
  PlaceKind.cave => Icons.landscape_outlined,
  PlaceKind.forest => Icons.forest_outlined,
  PlaceKind.mountain => Icons.terrain,
  PlaceKind.tower => Icons.cell_tower,
  PlaceKind.lake => Icons.water,
};

class RegionPainter extends CustomPainter {
  RegionPainter({
    required this.map,
    required this.terrain,
    required this.palette,
    required this.cell,
    required this.isDm,
    this.selectedPlaceId,
    this.selectedRouteId,
    this.dragging,
    this.markerIcons = const {},
    this.showNames = true,
    this.showGrid = false,
    this.textDirection = TextDirection.ltr,
  });

  final RegionMap map;
  final ui.Picture terrain;
  final RegionPalette palette;
  final double cell;
  final bool isDm;
  final String? selectedPlaceId;
  final String? selectedRouteId;

  /// A place being dragged to a new cell (DM editing).
  final (String, int, int)? dragging;

  /// Marker id → icon drawn in the pin's head.
  final Map<String, IconData> markerIcons;
  final bool showNames;

  /// The DM's editing grid.
  final bool showGrid;
  final TextDirection textDirection;

  Rect _cellRect(int x, int y) => Rect.fromLTWH(x * cell, y * cell, cell, cell);

  Offset _center((int, int) c) =>
      Offset((c.$1 + 0.5) * cell, (c.$2 + 0.5) * cell);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPicture(terrain);

    if (showGrid) {
      final g = Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..strokeWidth = 1;
      for (var x = 0; x <= RegionGrid.columns; x++) {
        canvas.drawLine(Offset(x * cell, 0), Offset(x * cell, size.height), g);
      }
      for (var y = 0; y <= RegionGrid.rows; y++) {
        canvas.drawLine(Offset(0, y * cell), Offset(size.width, y * cell), g);
      }
    }

    final layout = map.layout;
    final visibleRoutes = {for (final r in map.routes) r.id};
    final visiblePlaces = {for (final p in map.places) p.id};

    // Undiscovered routes (players): a faint trail under the haze.
    final ghostRoutes = [
      for (final MapEntry(:key, :value) in layout.routeCells.entries)
        if (!visibleRoutes.contains(key)) value,
    ];
    final ghostPaint = Paint()..color = palette.ghost.withValues(alpha: 0.6);
    for (final cells in ghostRoutes) {
      _path(canvas, cells, cell * 0.34, ghostPaint);
    }

    // Routes: a wide sandy band with a darker rim.
    for (final r in map.routes) {
      final cells = map.routeCells(r);
      final selected = r.id == selectedRouteId;
      _path(
        canvas,
        cells,
        cell * 0.62,
        Paint()..color = selected ? palette.highlight : palette.pathEdge,
      );
      _path(canvas, cells, cell * 0.48, Paint()..color = palette.path);
    }

    // Undiscovered places: blank blocks, no names.
    final ghostPlaces = [
      for (final p in layout.places)
        if (!visiblePlaces.contains(p.id)) p,
    ];
    for (final p in ghostPlaces) {
      final r = _cellRect(p.x, p.y).deflate(cell * 0.2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(cell * 0.08)),
        Paint()..color = palette.ghost,
      );
    }

    // Places.
    final labels = <(String, Offset)>[];
    for (final place in map.places) {
      var (x, y) = (place.x, place.y);
      if (dragging case (final id, final dx, final dy) when id == place.id) {
        (x, y) = (dx, dy);
      }
      final r = _cellRect(x, y);
      if (place.id == selectedPlaceId || dragging?.$1 == place.id) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            r.inflate(cell * 0.08),
            Radius.circular(cell * 0.2),
          ),
          Paint()..color = palette.highlight,
        );
      }
      _place(canvas, place.kind, r);
      if (showNames && place.name.isNotEmpty) {
        labels.add((place.name, Offset(r.center.dx, r.bottom + 1)));
      }
    }

    // Haze over what players haven't discovered; lighter for the DM, who
    // sees through it.
    if (isDm) {
      _haze(
        canvas,
        size,
        [
          for (final p in map.places)
            if (p.hidden) (p.x, p.y),
        ],
        [
          for (final r in map.routes)
            if (r.hidden) map.routeCells(r),
        ],
        0.35,
      );
    } else {
      _haze(
        canvas,
        size,
        [for (final p in ghostPlaces) (p.x, p.y)],
        ghostRoutes,
        0.8,
      );
    }

    for (final (text, at) in labels) {
      _label(canvas, text, at);
    }

    // Party markers: map pins standing on the place, side by side when
    // several groups share it.
    final byPlace = <String, List<PartyMarker>>{};
    for (final m in map.markers) {
      byPlace.putIfAbsent(m.placeId, () => []).add(m);
    }
    for (final MapEntry(key: placeId, value: markers) in byPlace.entries) {
      final place = map.placeById(placeId);
      if (place == null) continue;
      final r = _cellRect(place.x, place.y);
      for (final (i, m) in markers.indexed) {
        final shift = (i - (markers.length - 1) / 2) * cell * 0.62;
        _pin(
          canvas,
          Offset(r.center.dx + shift, r.center.dy - cell * 0.05),
          markerIcons[m.id] ?? Icons.catching_pokemon,
        );
      }
    }
  }

  /// A classic map pin whose tip touches [tip], with [icon] in its head.
  void _pin(Canvas canvas, Offset tip, IconData icon) {
    final rHead = cell * 0.3;
    final head = tip.translate(0, -cell * 0.62);
    Path shape(double grow) {
      final rr = rHead + grow;
      // Where the pin's sides leave the round head, below its middle.
      const angle = 0.62;
      final left = head + Offset(-rr * math.cos(angle), rr * math.sin(angle));
      return Path()
        ..moveTo(tip.dx, tip.dy + grow)
        ..lineTo(left.dx, left.dy)
        ..arcTo(
          Rect.fromCircle(center: head, radius: rr),
          math.pi - angle,
          math.pi + 2 * angle,
          false,
        )
        ..close();
    }

    canvas.drawOval(
      Rect.fromCenter(center: tip, width: cell * 0.36, height: cell * 0.12),
      Paint()..color = Colors.black.withValues(alpha: 0.3),
    );
    canvas.drawPath(shape(cell * 0.05), Paint()..color = Colors.white);
    canvas.drawPath(shape(0), Paint()..color = palette.party);
    canvas.drawCircle(head, rHead * 0.78, Paint()..color = Colors.white);
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: rHead * 1.25,
          color: palette.party,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    tp.paint(canvas, head - Offset(tp.width / 2, tp.height / 2));
  }

  void _place(Canvas canvas, PlaceKind kind, Rect r) {
    final rim = Paint()..color = Colors.white;
    final shadow = Paint()..color = Colors.black.withValues(alpha: 0.25);
    if (kind.isSettlement) {
      final city = kind == PlaceKind.city;
      final block = city ? r.deflate(cell * 0.06) : r.deflate(cell * 0.18);
      final radius = Radius.circular(cell * 0.12);
      canvas.drawRRect(
        RRect.fromRectAndRadius(block.shift(Offset(0, cell * 0.06)), radius),
        shadow,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(block.inflate(cell * 0.05), radius),
        rim,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(block, radius),
        Paint()..color = city ? palette.city : palette.town,
      );
      // A light top edge for a raised-block look.
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(
            block.left,
            block.top,
            block.width,
            block.height * 0.28,
          ),
          topLeft: radius,
          topRight: radius,
        ),
        Paint()..color = palette.roof.withValues(alpha: 0.45),
      );
      return;
    }
    final spot = r.deflate(cell * 0.14);
    canvas.drawCircle(
      spot.center.translate(0, cell * 0.05),
      spot.width / 2,
      shadow,
    );
    canvas.drawCircle(spot.center, spot.width / 2 + cell * 0.05, rim);
    canvas.drawCircle(
      spot.center,
      spot.width / 2,
      Paint()..color = palette.spot,
    );
    _icon(canvas, placeIcon(kind), spot.center, cell * 0.46);
  }

  /// Soft clouds over [places] and [routes], as one evenly faded layer.
  void _haze(
    Canvas canvas,
    Size size,
    List<(int, int)> places,
    List<List<(int, int)>> routes,
    double opacity,
  ) {
    if (places.isEmpty && routes.isEmpty) return;
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..color = Colors.black.withValues(alpha: opacity),
    );
    final cloud = Paint()
      ..color = palette.haze
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.45);
    for (final p in places) {
      canvas.drawCircle(_center(p), cell * 1.15, cloud);
    }
    for (final cells in routes) {
      if (cells.length < 3) continue;
      for (final c in cells.sublist(1, cells.length - 1)) {
        canvas.drawCircle(_center(c), cell * 0.7, cloud);
      }
    }
    canvas.restore();
  }

  /// A solid band of [width] through the centers of [cells].
  void _path(Canvas canvas, List<(int, int)> cells, double width, Paint p) {
    for (var i = 0; i + 1 < cells.length; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromPoints(
            _center(cells[i]),
            _center(cells[i + 1]),
          ).inflate(width / 2),
          Radius.circular(width / 2),
        ),
        p,
      );
    }
  }

  void _icon(Canvas canvas, IconData icon, Offset center, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: size,
          color: Colors.white,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _label(Canvas canvas, String text, Offset topCenter) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white,
          fontSize: cell * 0.3,
          fontWeight: FontWeight.w700,
          shadows: const [
            Shadow(color: Colors.black87, offset: Offset(1, 1)),
            Shadow(color: Colors.black87, offset: Offset(-1, -1)),
            Shadow(color: Colors.black87, offset: Offset(1, -1)),
            Shadow(color: Colors.black87, offset: Offset(-1, 1)),
          ],
        ),
      ),
      textDirection: textDirection,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: cell * 3);
    tp.paint(canvas, topCenter - Offset(tp.width / 2, 0));
  }

  @override
  bool shouldRepaint(RegionPainter old) =>
      old.map != map ||
      old.terrain != terrain ||
      old.palette.party != palette.party ||
      old.selectedPlaceId != selectedPlaceId ||
      old.selectedRouteId != selectedRouteId ||
      old.dragging != dragging ||
      old.showNames != showNames ||
      old.showGrid != showGrid ||
      old.isDm != isDm ||
      old.cell != cell;
}
