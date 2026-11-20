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
import '../admin/audience_picker.dart';
import 'place_sheet.dart';

/// The region artwork. Places and pins are stored as fractions of it, so
/// another image of the same shape can replace it.
const regionImageAsset = 'assets/images/region.webp';
const regionImageSize = Size(1080, 1080);

/// The icon in a party marker's pin: the player's own when the group is a
/// single player, a Poké Ball for a group.
IconData markerIcon(PartyMarker m, List<Member> players) {
  final uids = m.members([for (final p in players) p.uid]);
  if (uids.length == 1) {
    final p = players.where((p) => p.uid == uids.single).firstOrNull;
    if (p != null) return p.icon.icon;
  }
  return Icons.catching_pokemon;
}

/// The region map: the region image with floating place names and the
/// party's pin(s) on top. Names and pins keep their size while zooming.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _transform = TransformationController();
  Size? _fittedTo;
  var _fitScale = 1.0;
  var _editing = false;
  var _names = true;

  /// What's being dragged ('place:id' / 'marker:id') and where it is now.
  (String, Offset)? _drag;

  static const _image = regionImageSize;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  double get _scale => _transform.value.getMaxScaleOnAxis();

  /// Shows the whole image, once and whenever the window resizes (or on
  /// request with [force]).
  void _fit(Size viewport, {bool force = false}) {
    if (!force && _fittedTo == viewport) return;
    _fittedTo = viewport;
    final scale = math.min(
      viewport.width / _image.width,
      viewport.height / _image.height,
    );
    _fitScale = scale;
    _transform.value = Matrix4.identity()
      ..translateByDouble(
        (viewport.width - _image.width * scale) / 2,
        (viewport.height - _image.height * scale) / 2,
        0,
        1,
      )
      ..scaleByDouble(scale, scale, 1, 1);
  }

  /// Zooms in on ([x], [y]) (fractions of the image).
  void _focus(double x, double y) {
    final viewport = _fittedTo;
    if (viewport == null) return;
    final scale = math.max(_scale, _fitScale * 3);
    _transform.value = Matrix4.identity()
      ..translateByDouble(
        viewport.width / 2 - x * _image.width * scale,
        viewport.height / 2 - y * _image.height * scale,
        0,
        1,
      )
      ..scaleByDouble(scale, scale, 1, 1);
  }

  /// The point of the image (as fractions) in the middle of the screen.
  Offset _center() {
    final viewport = _fittedTo ?? _image;
    final p = MatrixUtils.transformPoint(
      Matrix4.inverted(_transform.value),
      viewport.center(Offset.zero),
    );
    return Offset(
      (p.dx / _image.width).clamp(0.05, 0.95),
      (p.dy / _image.height).clamp(0.05, 0.95),
    );
  }

  Offset _onScreen(double x, double y) => MatrixUtils.transformPoint(
    _transform.value,
    Offset(x * _image.width, y * _image.height),
  );

  void _dragBy(String key, Offset start, Offset screenDelta) {
    final from = _drag?.$1 == key ? _drag!.$2 : start;
    final s = _scale;
    final next = Offset(
      (from.dx + screenDelta.dx / s / _image.width).clamp(0.0, 1.0),
      (from.dy + screenDelta.dy / s / _image.height).clamp(0.0, 1.0),
    );
    setState(() => _drag = (key, next));
  }

  Future<void> _dragEnd(
    String key,
    Future<void> Function(double x, double y) save,
  ) async {
    final drag = _drag;
    if (drag == null || drag.$1 != key) return;
    try {
      await save(drag.$2.dx, drag.$2.dy);
    } finally {
      // Keep the dropped position until the update comes back.
      if (mounted && _drag?.$1 == key) setState(() => _drag = null);
    }
  }

  /// DM editing: tapping the map names a new spot there.
  Future<void> _onMapTap(Offset local) async {
    if (!_editing || !ref.read(isDmProvider)) return;
    await showPlaceEditor(
      context,
      MapPlace(
        id: '',
        name: '',
        x: local.dx / _image.width,
        y: local.dy / _image.height,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isDm = ref.watch(isDmProvider);
    final region = ref.watch(regionMapProvider);
    final players = ref.watch(playersProvider);
    final cid = ref.watch(currentCampaignIdProvider);
    final repo = ref.read(regionRepositoryProvider);
    final map = region.value;
    final editing = _editing && isDm;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.navMap),
        actions: [
          IconButton(
            tooltip: l.mapFit,
            onPressed: () {
              if (_fittedTo case final size?) _fit(size, force: true);
            },
            icon: const Icon(Icons.fit_screen_outlined),
          ),
          if (map?.markers.firstOrNull case final m?)
            IconButton(
              tooltip: l.mapShowParty,
              onPressed: () => _focus(m.x, m.y),
              icon: const Icon(Icons.my_location),
            )
          else if (isDm && map != null && cid != null)
            IconButton(
              tooltip: l.mapPlaceParty,
              onPressed: () {
                final at = _center();
                repo.placeParty(cid, at.dx, at.dy, map);
              },
              icon: const Icon(Icons.add_location_alt_outlined),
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
              onPressed: () => setState(() => _editing = !_editing),
              icon: const Icon(Icons.edit_outlined),
              selectedIcon: const Icon(Icons.edit_off_outlined),
            ),
        ],
      ),
      body: switch (region) {
        AsyncError(:final error) => Center(
          child: Text(l.errorGeneric('$error')),
        ),
        AsyncData(value: final map) => LayoutBuilder(
          builder: (context, box) {
            _fit(box.biggest);
            final fit = _fitScale;
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.surfaceContainerHigh,
                    child: InteractiveViewer(
                      transformationController: _transform,
                      constrained: false,
                      minScale: fit * 0.8,
                      maxScale: fit * 8,
                      boundaryMargin: EdgeInsets.all(
                        math.max(box.maxWidth, box.maxHeight) / 2,
                      ),
                      child: GestureDetector(
                        onTapUp: editing
                            ? (d) => _onMapTap(d.localPosition)
                            : null,
                        child: Image.asset(
                          regionImageAsset,
                          key: const ValueKey('region-image'),
                          width: _image.width,
                          height: _image.height,
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ),
                ),
                // Names and pins float above the image at a fixed size.
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _transform,
                    builder: (context, _) => Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        if (_names || editing)
                          for (final p in map.places)
                            _anchored(
                              _dragPos('place:${p.id}', p.x, p.y),
                              _FloatingLabel(
                                key: ValueKey('place-${p.id}'),
                                name: p.name,
                                hidden: isDm && p.hidden,
                                lifted: _drag?.$1 == 'place:${p.id}',
                                onTap: () => showPlaceSheet(context, p.id),
                                onDrag: editing && cid != null
                                    ? (delta) => _dragBy(
                                        'place:${p.id}',
                                        Offset(p.x, p.y),
                                        delta,
                                      )
                                    : null,
                                onDragEnd: () => _dragEnd(
                                  'place:${p.id}',
                                  (x, y) => repo.movePlace(cid!, p.id, x, y),
                                ),
                              ),
                            ),
                        for (final m in map.markers)
                          _anchored(
                            _dragPos('marker:${m.id}', m.x, m.y),
                            _PartyPin(
                              key: ValueKey('pin-${m.id}'),
                              icon: markerIcon(m, players),
                              lifted: _drag?.$1 == 'marker:${m.id}',
                              onTap: () => showPartySheet(context, m.id),
                              onDrag: isDm && cid != null
                                  ? (delta) => _dragBy(
                                      'marker:${m.id}',
                                      Offset(m.x, m.y),
                                      delta,
                                    )
                                  : null,
                              onDragEnd: () => _dragEnd(
                                'marker:${m.id}',
                                (x, y) => repo.moveMarker(cid!, m.id, x, y),
                              ),
                            ),
                          ),
                      ],
                    ),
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Text(hint),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Offset _dragPos(String key, double x, double y) =>
      _drag?.$1 == key ? _drag!.$2 : Offset(x, y);

  /// Places [child] with its bottom centre on image point [at].
  Widget _anchored(Offset at, Widget child) {
    final p = _onScreen(at.dx, at.dy);
    return Positioned(
      left: p.dx,
      top: p.dy,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -1),
        child: child,
      ),
    );
  }

  String? _hint(AppLocalizations l, RegionMap map, bool isDm) {
    if (!isDm) return null;
    if (_editing) return l.mapEditHint;
    if (map.places.isEmpty && map.markers.isEmpty) return l.mapEmptyDm;
    return null;
  }
}

/// A place name hovering above its spot: it casts a shadow on the map and
/// lifts further when hovered, pressed or dragged.
class _FloatingLabel extends StatefulWidget {
  const _FloatingLabel({
    super.key,
    required this.name,
    required this.hidden,
    required this.lifted,
    required this.onTap,
    required this.onDrag,
    required this.onDragEnd,
  });

  final String name;

  /// Not discovered by any player yet (only the DM sees it, dimmed).
  final bool hidden;
  final bool lifted;
  final VoidCallback onTap;
  final ValueChanged<Offset>? onDrag;
  final VoidCallback onDragEnd;

  @override
  State<_FloatingLabel> createState() => _FloatingLabelState();
}

class _FloatingLabelState extends State<_FloatingLabel> {
  var _hover = false;
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final up = widget.lifted || _hover || _pressed;
    const duration = Duration(milliseconds: 160);
    final drag = widget.onDrag;

    return MouseRegion(
      cursor: drag != null ? SystemMouseCursors.grab : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onPanStart: drag == null
            ? null
            : (_) => HapticFeedback.selectionClick(),
        onPanUpdate: drag == null ? null : (d) => drag(d.delta),
        onPanEnd: drag == null ? null : (_) => widget.onDragEnd(),
        child: Opacity(
          opacity: widget.hidden ? 0.6 : 1,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSlide(
                duration: duration,
                curve: Curves.easeOut,
                offset: Offset(0, up ? -0.2 : 0),
                child: AnimatedScale(
                  duration: duration,
                  scale: up ? 1.08 : 1,
                  child: AnimatedContainer(
                    duration: duration,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: up ? scheme.primary : scheme.outlineVariant,
                        width: up ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: up ? 0.35 : 0.25,
                          ),
                          blurRadius: up ? 14 : 6,
                          offset: Offset(0, up ? 9 : 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.hidden) ...[
                          Icon(
                            Icons.visibility_off_outlined,
                            size: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          widget.name,
                          style: text.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // A thin stem down to the exact spot.
              Container(width: 2, height: 6, color: scheme.surface),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.surface, width: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A classic map pin whose tip marks where (part of) the party is.
class _PartyPin extends StatelessWidget {
  const _PartyPin({
    super.key,
    required this.icon,
    required this.lifted,
    required this.onTap,
    required this.onDrag,
    required this.onDragEnd,
  });

  final IconData icon;
  final bool lifted;
  final VoidCallback onTap;
  final ValueChanged<Offset>? onDrag;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final drag = onDrag;
    return MouseRegion(
      cursor: drag != null ? SystemMouseCursors.grab : SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onPanStart: drag == null
            ? null
            : (_) => HapticFeedback.selectionClick(),
        onPanUpdate: drag == null ? null : (d) => drag(d.delta),
        onPanEnd: drag == null ? null : (_) => onDragEnd(),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 160),
          scale: lifted ? 1.2 : 1,
          alignment: Alignment.bottomCenter,
          child: CustomPaint(
            size: const Size(40, 54),
            painter: _PinPainter(
              icon: icon,
              color: Theme.of(context).colorScheme.primary,
              textDirection: Directionality.of(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  const _PinPainter({
    required this.icon,
    required this.color,
    required this.textDirection,
  });

  final IconData icon;
  final Color color;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final tip = Offset(size.width / 2, size.height - 3);
    final rHead = size.width * 0.4;
    final head = Offset(size.width / 2, rHead + 2);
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
      Rect.fromCenter(center: tip, width: size.width * 0.5, height: 6),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawPath(shape(2), Paint()..color = Colors.white);
    canvas.drawPath(shape(0), Paint()..color = color);
    canvas.drawCircle(head, rHead * 0.78, Paint()..color = Colors.white);
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: rHead * 1.25,
          color: color,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    tp.paint(canvas, head - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_PinPainter old) => old.icon != icon || old.color != color;
}

/// Who's at a pin, and (DM) splitting the party up or bringing it together.
Future<void> showPartySheet(BuildContext context, String markerId) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => _PartySheet(markerId: markerId),
    );

class _PartySheet extends ConsumerWidget {
  const _PartySheet({required this.markerId});

  final String markerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final map = ref.watch(regionMapProvider).value ?? const RegionMap();
    final marker = map.markerById(markerId);
    if (marker == null) return const SizedBox(height: 120);
    final isDm = ref.watch(isDmProvider);
    final players = ref.watch(playersProvider);
    final cid = ref.read(currentCampaignIdProvider);
    final repo = ref.read(regionRepositoryProvider);
    final uids = [for (final p in players) p.uid];
    final here = marker.members(uids);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(markerIcon(marker, players)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isDm
                        ? l.mapGroupHere(
                            audienceLabel(l, marker.audience, players),
                          )
                        : l.mapYouAreHere,
                    style: text.titleMedium,
                  ),
                ),
              ],
            ),
            if (isDm && cid != null) ...[
              const SizedBox(height: 8),
              Text(l.mapDragPin, style: text.bodySmall),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (here.length > 1)
                    OutlinedButton.icon(
                      onPressed: () async {
                        final group = await showAudiencePicker(
                          context,
                          current: const [],
                          players: [
                            for (final p in players)
                              if (here.contains(p.uid)) p,
                          ],
                        );
                        if (group == null) return;
                        await repo.splitParty(
                          cid,
                          from: marker,
                          group: Audience.isEveryone(group) ? here : group,
                          playerUids: uids,
                        );
                        if (context.mounted) Navigator.pop(context);
                      },
                      icon: const Icon(Icons.call_split),
                      label: Text(l.mapSplit),
                    ),
                  if (map.markers.length > 1)
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        await repo.placeParty(cid, marker.x, marker.y, map);
                        if (context.mounted) Navigator.pop(context);
                      },
                      icon: const Icon(Icons.merge),
                      label: Text(l.mapGather),
                    ),
                  TextButton.icon(
                    onPressed: () async {
                      await repo.clearParty(cid, map);
                      if (context.mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.location_off_outlined),
                    label: Text(l.mapRemoveParty),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
