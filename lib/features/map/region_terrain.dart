import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../data/models/region.dart';

/// Colours of the region's terrain.
class TerrainPalette {
  const TerrainPalette({
    required this.deepSea,
    required this.sea,
    required this.shallow,
    required this.coast,
    required this.land,
    required this.meadow,
    required this.highland,
    required this.forest,
    required this.rock,
    required this.lake,
  });

  final Color deepSea,
      sea,
      shallow,
      coast,
      land,
      meadow,
      highland,
      forest,
      rock,
      lake;

  static const light = TerrainPalette(
    deepSea: Color(0xFF2E8FB8),
    sea: Color(0xFF45A9D1),
    shallow: Color(0xFF79C8E6),
    coast: Color(0xFFF4F1E4),
    land: Color(0xFF6DB35A),
    meadow: Color(0xFF8CC66A),
    highland: Color(0xFFB9C27A),
    forest: Color(0xFF3F8A45),
    rock: Color(0xFF9C8A6A),
    lake: Color(0xFF5AB7DD),
  );

  static const dark = TerrainPalette(
    deepSea: Color(0xFF0F2A3D),
    sea: Color(0xFF163A54),
    shallow: Color(0xFF235676),
    coast: Color(0xFFB9B3A0),
    land: Color(0xFF3E6E38),
    meadow: Color(0xFF4F8044),
    highland: Color(0xFF7A7D52),
    forest: Color(0xFF29552D),
    rock: Color(0xFF6B5E49),
    lake: Color(0xFF2D6E8F),
  );

  @override
  bool operator ==(Object other) =>
      other is TerrainPalette && other.land == land && other.sea == sea;

  @override
  int get hashCode => Object.hash(land, sea);
}

/// A scalar field sampled on a fine grid; land is where it's above a level.
class _Field {
  _Field(this.w, this.h) : v = Float64List(w * h);

  final int w, h;
  final Float64List v;

  double at(int i, int j) => v[j * w + i];
}

/// The land, drawn once per layout as a picture: a smooth "metaball" field
/// around every place and route, so the coast flows freely across the grid
/// and close places merge into one landmass.
class RegionTerrain {
  RegionTerrain(this.layout, {required this.cell, required this.palette});

  final RegionLayout layout;
  final double cell;
  final TerrainPalette palette;

  /// Samples per grid cell.
  static const _res = 4;

  Size get size => Size(RegionGrid.columns * cell, RegionGrid.rows * cell);

  late final ui.Picture picture = _draw();

  _Field _field(
    Iterable<(double, double, double)> sources, {
    required double sigma,
    double noise = 0,
  }) {
    final w = RegionGrid.columns * _res + 1;
    final h = RegionGrid.rows * _res + 1;
    final f = _Field(w, h);
    final reach = sigma * 3.5;
    final twoS2 = 2 * sigma * sigma;
    for (final (sx, sy, weight) in sources) {
      final i0 = math.max(0, ((sx - reach) * _res).floor());
      final i1 = math.min(w - 1, ((sx + reach) * _res).ceil());
      final j0 = math.max(0, ((sy - reach) * _res).floor());
      final j1 = math.min(h - 1, ((sy + reach) * _res).ceil());
      for (var j = j0; j <= j1; j++) {
        final dy = j / _res - sy;
        for (var i = i0; i <= i1; i++) {
          final dx = i / _res - sx;
          f.v[j * w + i] += weight * math.exp(-(dx * dx + dy * dy) / twoS2);
        }
      }
    }
    if (noise > 0) {
      for (var j = 0; j < h; j++) {
        for (var i = 0; i < w; i++) {
          final n = _noise(i / _res * 0.7, j / _res * 0.7) - 0.5;
          // Only wobble near the coast, not out in the open sea.
          final k = j * w + i;
          if (f.v[k] > 0.05) f.v[k] += n * noise;
        }
      }
    }
    return f;
  }

  /// The area where [f] ≥ [level], as one path (marching squares).
  Path _contour(_Field f, double level) {
    final path = Path();
    final s = cell / _res;
    for (var j = 0; j + 1 < f.h; j++) {
      var runStart = -1;
      void flushRun(int end) {
        if (runStart >= 0) {
          path.addRect(
            Rect.fromLTRB(runStart * s, j * s, end * s, (j + 1) * s),
          );
          runStart = -1;
        }
      }

      for (var i = 0; i + 1 < f.w; i++) {
        final a = f.at(i, j), b = f.at(i + 1, j);
        final c = f.at(i + 1, j + 1), d = f.at(i, j + 1);
        final inA = a >= level, inB = b >= level;
        final inC = c >= level, inD = d >= level;
        if (inA && inB && inC && inD) {
          if (runStart < 0) runStart = i;
          continue;
        }
        flushRun(i);
        if (!inA && !inB && !inC && !inD) continue;
        // Walk the square's corners clockwise, adding corners inside and
        // the interpolated crossings on edges that change side.
        final corners = [
          (Offset(i * s, j * s), a),
          (Offset((i + 1) * s, j * s), b),
          (Offset((i + 1) * s, (j + 1) * s), c),
          (Offset(i * s, (j + 1) * s), d),
        ];
        final poly = <Offset>[];
        for (var k = 0; k < 4; k++) {
          final (p, pv) = corners[k];
          final (q, qv) = corners[(k + 1) % 4];
          if (pv >= level) poly.add(p);
          if ((pv >= level) != (qv >= level)) {
            final t = (level - pv) / (qv - pv);
            poly.add(Offset.lerp(p, q, t)!);
          }
        }
        if (poly.length >= 3) path.addPolygon(poly, true);
      }
      flushRun(f.w - 1);
    }
    return path;
  }

  ui.Picture _draw() {
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    final full = Offset.zero & size;
    final paint = Paint();

    // Deep sea fading to a lighter sea near the land.
    canvas.drawRect(full, paint..color = palette.deepSea);

    double px(int x) => x + 0.5;
    final placeSources = [
      for (final p in layout.places) (px(p.x), px(p.y), 1.0),
    ];
    final occupied = {for (final p in layout.places) (p.x, p.y)};
    final routeSources = [
      for (final cells in layout.routeCells.values)
        for (final (x, y) in cells)
          if (!occupied.contains((x, y))) (px(x), px(y), 0.32),
    ];
    final all = [...placeSources, ...routeSources];
    if (all.isEmpty) {
      canvas.drawRect(full, paint..color = palette.sea);
      return rec.endRecording();
    }

    final land = _field(all, sigma: 1.5, noise: 0.22);
    canvas.drawPath(_contour(land, 0.05), paint..color = palette.sea);
    canvas.drawPath(_contour(land, 0.16), paint..color = palette.shallow);
    canvas.drawPath(_contour(land, 0.3), paint..color = palette.coast);
    canvas.drawPath(_contour(land, 0.36), paint..color = palette.land);
    canvas.drawPath(_contour(land, 0.95), paint..color = palette.meadow);
    canvas.drawPath(_contour(land, 1.9), paint..color = palette.highland);

    // Terrain around landmarks: forests, rocky ground, lakes.
    Iterable<(double, double, double)> of(Set<PlaceKind> kinds) => [
      for (final p in layout.places)
        if (kinds.contains(p.kind)) (px(p.x), px(p.y), 1.0),
    ];
    final forests = of({PlaceKind.forest});
    if (forests.isNotEmpty) {
      final f = _field(forests, sigma: 1.0, noise: 0.3);
      canvas.drawPath(_contour(f, 0.3), paint..color = palette.forest);
      _trees(canvas, f, 0.45);
    }
    final rocks = of({PlaceKind.mountain, PlaceKind.cave});
    if (rocks.isNotEmpty) {
      final f = _field(rocks, sigma: 1.0, noise: 0.3);
      canvas.drawPath(_contour(f, 0.3), paint..color = palette.rock);
      _peaks(canvas, f, 0.5);
    }
    final lakes = of({PlaceKind.lake});
    if (lakes.isNotEmpty) {
      final f = _field(lakes, sigma: 0.9, noise: 0.25);
      canvas.drawPath(_contour(f, 0.3), paint..color = palette.coast);
      canvas.drawPath(_contour(f, 0.38), paint..color = palette.lake);
    }
    return rec.endRecording();
  }

  /// Little round trees scattered where the forest is dense.
  void _trees(Canvas canvas, _Field f, double level) {
    final dark = Paint()
      ..color = Color.lerp(palette.forest, Colors.black, 0.3)!;
    final top = Paint()
      ..color = Color.lerp(palette.forest, Colors.white, 0.15)!;
    for (var j = 0; j < f.h; j += 2) {
      for (var i = (j ~/ 2).isEven ? 0 : 1; i < f.w; i += 2) {
        if (f.at(i, j) < level) continue;
        final c = Offset(i * cell / _res, j * cell / _res);
        canvas.drawCircle(c.translate(0, cell * 0.05), cell * 0.13, dark);
        canvas.drawCircle(c, cell * 0.11, top);
      }
    }
  }

  /// Small peaks where the ground is rocky.
  void _peaks(Canvas canvas, _Field f, double level) {
    final shade = Paint()..color = Color.lerp(palette.rock, Colors.black, 0.3)!;
    final snow = Paint()..color = Color.lerp(palette.rock, Colors.white, 0.55)!;
    for (var j = 1; j < f.h; j += 3) {
      for (var i = (j ~/ 3).isEven ? 1 : 2; i < f.w; i += 3) {
        if (f.at(i, j) < level) continue;
        final c = Offset(i * cell / _res, j * cell / _res);
        final r = cell * 0.2;
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r, c.dy + r * 0.6)
            ..lineTo(c.dx, c.dy - r * 0.8)
            ..lineTo(c.dx + r, c.dy + r * 0.6)
            ..close(),
          shade,
        );
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.35, c.dy - r * 0.25)
            ..lineTo(c.dx, c.dy - r * 0.8)
            ..lineTo(c.dx + r * 0.35, c.dy - r * 0.25)
            ..close(),
          snow,
        );
      }
    }
  }

  /// Smooth value noise in [0, 1], the same for everyone.
  static double _noise(double x, double y) {
    final x0 = x.floor(), y0 = y.floor();
    final fx = x - x0, fy = y - y0;
    double r(int i, int j) {
      var n = i * 374761393 + j * 668265263;
      n = (n ^ (n >> 13)) * 1274126177;
      return ((n ^ (n >> 16)) & 0xffff) / 0xffff;
    }

    double s(double t) => t * t * (3 - 2 * t);
    final a = r(x0, y0), b = r(x0 + 1, y0);
    final c = r(x0, y0 + 1), d = r(x0 + 1, y0 + 1);
    final u = s(fx), v = s(fy);
    return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
  }
}
