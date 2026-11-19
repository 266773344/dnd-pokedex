import 'package:material_ui/material_ui.dart';

import '../../data/models/region.dart';

/// Our own retro look: a pixel island around everything known, routes as
/// sandy paths, settlements as blocks, landmarks as icons.
class RegionPalette {
  const RegionPalette({
    required this.sea,
    required this.seaLine,
    required this.land,
    required this.shore,
    required this.path,
    required this.pathEdge,
    required this.city,
    required this.town,
    required this.roof,
    required this.ink,
    required this.highlight,
    required this.party,
  });

  factory RegionPalette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return dark
        ? RegionPalette(
            sea: const Color(0xFF14324A),
            seaLine: const Color(0xFF1B4060),
            land: const Color(0xFF3F6B3A),
            shore: const Color(0xFF2C4F2A),
            path: const Color(0xFFB59A62),
            pathEdge: const Color(0xFF7A6640),
            city: const Color(0xFFD9573F),
            town: const Color(0xFF4F8FD1),
            roof: const Color(0xFFF2E8D5),
            ink: const Color(0xFFF2E8D5),
            highlight: const Color(0xFFFFE066),
            party: scheme.primary,
          )
        : RegionPalette(
            sea: const Color(0xFF6FB3D9),
            seaLine: const Color(0xFF86C2E3),
            land: const Color(0xFF8CC872),
            shore: const Color(0xFF5E9A4D),
            path: const Color(0xFFE8D29A),
            pathEdge: const Color(0xFFB79C5E),
            city: const Color(0xFFD9483B),
            town: const Color(0xFF3C7DC4),
            roof: const Color(0xFFFFF8E6),
            ink: const Color(0xFF2B2B2B),
            highlight: const Color(0xFFFFD43B),
            party: scheme.primary,
          );
  }

  final Color sea,
      seaLine,
      land,
      shore,
      path,
      pathEdge,
      city,
      town,
      roof,
      ink,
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
    required this.palette,
    required this.cell,
    this.selectedPlaceId,
    this.selectedRouteId,
    this.markerLabels = const {},
    this.showNames = true,
    this.showGrid = false,
    this.textDirection = TextDirection.ltr,
  });

  final RegionMap map;
  final RegionPalette palette;
  final double cell;
  final String? selectedPlaceId;
  final String? selectedRouteId;

  /// Marker id → short label (initials), drawn on the marker.
  final Map<String, String> markerLabels;
  final bool showNames;

  /// The DM's editing grid.
  final bool showGrid;
  final TextDirection textDirection;

  Rect _cellRect(int x, int y, [double inset = 0]) => Rect.fromLTWH(
    x * cell + inset,
    y * cell + inset,
    cell - 2 * inset,
    cell - 2 * inset,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;

    // Sea with a few retro wave lines.
    canvas.drawRect(Offset.zero & size, p..color = palette.sea);
    p.color = palette.seaLine;
    for (var y = 0; y < RegionGrid.rows; y++) {
      for (var x = (y % 2) * 2; x < RegionGrid.columns; x += 4) {
        canvas.drawRect(
          Rect.fromLTWH(
            x * cell + cell * 0.25,
            y * cell + cell * 0.5,
            cell * 0.5,
            cell * 0.08,
          ),
          p,
        );
      }
    }

    // Land: shore ring first, then the island on top.
    final land = map.land(margin: 1);
    p.color = palette.shore;
    for (final (x, y) in land) {
      canvas.drawRect(_cellRect(x, y).inflate(cell * 0.12), p);
    }
    p.color = palette.land;
    for (final (x, y) in land) {
      canvas.drawRect(_cellRect(x, y).inflate(0.5), p);
    }

    if (showGrid) {
      final g = Paint()
        ..color = palette.ink.withValues(alpha: 0.12)
        ..strokeWidth = 1;
      for (var x = 0; x <= RegionGrid.columns; x++) {
        canvas.drawLine(Offset(x * cell, 0), Offset(x * cell, size.height), g);
      }
      for (var y = 0; y <= RegionGrid.rows; y++) {
        canvas.drawLine(Offset(0, y * cell), Offset(size.width, y * cell), g);
      }
    }

    // Routes.
    for (final r in map.routes) {
      final cells = map.routeCells(r);
      // Hidden items fade as a whole, so overlapping parts don't blotch.
      if (r.hidden) _fade(canvas, size);
      const faded = 1.0;
      final selected = r.id == selectedRouteId;
      p.color = (selected ? palette.highlight : palette.pathEdge).withValues(
        alpha: faded,
      );
      _path(canvas, cells, cell * 0.5, p);
      p.color = palette.path.withValues(alpha: faded);
      _path(canvas, cells, cell * 0.34, p);
      if (r.hidden) canvas.restore();
    }

    // Places.
    for (final place in map.places) {
      if (place.hidden) _fade(canvas, size);
      const faded = 1.0;
      final r = _cellRect(place.x, place.y);
      if (place.id == selectedPlaceId) {
        canvas.drawRect(
          r.inflate(cell * 0.12),
          Paint()..color = palette.highlight,
        );
      }
      if (place.kind.isSettlement) {
        final city = place.kind == PlaceKind.city;
        final block = city ? r.deflate(cell * 0.06) : r.deflate(cell * 0.14);
        canvas.drawRect(
          block.inflate(cell * 0.06),
          p..color = palette.ink.withValues(alpha: faded),
        );
        canvas.drawRect(
          block,
          p
            ..color = (city ? palette.city : palette.town).withValues(
              alpha: faded,
            ),
        );
        // A roof stripe for the retro block look.
        canvas.drawRect(
          Rect.fromLTWH(block.left, block.top, block.width, block.height * 0.3),
          p..color = palette.roof.withValues(alpha: 0.55 * faded),
        );
      } else {
        canvas.drawRect(
          r.deflate(cell * 0.12),
          p..color = palette.roof.withValues(alpha: 0.85 * faded),
        );
        _icon(canvas, placeIcon(place.kind), r.center, cell * 0.62, faded);
      }
      if (showNames && place.name.isNotEmpty) {
        _label(canvas, place.name, Offset(r.center.dx, r.bottom + 1), faded);
      }
      if (place.hidden) canvas.restore();
    }

    // Party markers: a ball with initials, offset when several share a place.
    final byPlace = <String, List<PartyMarker>>{};
    for (final m in map.markers) {
      byPlace.putIfAbsent(m.placeId, () => []).add(m);
    }
    for (final MapEntry(key: placeId, value: markers) in byPlace.entries) {
      final place = map.placeById(placeId);
      if (place == null) continue;
      for (final (i, m) in markers.indexed) {
        final c = _cellRect(
          place.x,
          place.y,
        ).topRight.translate(-cell * 0.1 - i * cell * 0.42, cell * 0.1);
        final radius = cell * 0.24;
        canvas.drawCircle(c, radius + 2, Paint()..color = Colors.white);
        canvas.drawCircle(c, radius, Paint()..color = palette.party);
        final text = markerLabels[m.id];
        if (text != null && text.isNotEmpty) {
          final tp = TextPainter(
            text: TextSpan(
              text: text,
              style: TextStyle(
                color: Colors.white,
                fontSize: radius * 0.9,
                fontWeight: FontWeight.bold,
              ),
            ),
            textDirection: textDirection,
            maxLines: 1,
          )..layout();
          tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
        }
      }
    }
  }

  void _fade(Canvas canvas, Size size) => canvas.saveLayer(
    Offset.zero & size,
    Paint()..color = const Color(0x73000000),
  );

  /// A solid path of [width] through the centers of [cells].
  void _path(Canvas canvas, List<(int, int)> cells, double width, Paint p) {
    Offset center((int, int) c) =>
        Offset((c.$1 + 0.5) * cell, (c.$2 + 0.5) * cell);
    for (var i = 0; i + 1 < cells.length; i++) {
      canvas.drawRect(
        Rect.fromPoints(
          center(cells[i]),
          center(cells[i + 1]),
        ).inflate(width / 2),
        p,
      );
    }
  }

  void _icon(
    Canvas canvas,
    IconData icon,
    Offset center,
    double size,
    double a,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: size,
          color: palette.ink.withValues(alpha: a),
        ),
      ),
      textDirection: textDirection,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _label(Canvas canvas, String text, Offset topCenter, double a) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: a),
          fontSize: cell * 0.3,
          fontWeight: FontWeight.w600,
          shadows: const [
            Shadow(color: Colors.black, offset: Offset(1, 1)),
            Shadow(color: Colors.black, offset: Offset(-1, -1)),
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
      old.palette.party != palette.party ||
      old.palette.sea != palette.sea ||
      old.selectedPlaceId != selectedPlaceId ||
      old.selectedRouteId != selectedRouteId ||
      old.showNames != showNames ||
      old.showGrid != showGrid ||
      old.cell != cell;
}
