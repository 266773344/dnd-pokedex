import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/party.dart';
import '../../data/models/region.dart';
import '../../data/repositories/region_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../admin/audience_picker.dart';
import '../party/encounter_log_screen.dart';
import 'map_screen.dart';
import 'region_painter.dart';

String placeKindLabel(AppLocalizations l, PlaceKind k) => switch (k) {
  PlaceKind.city => l.placeCity,
  PlaceKind.town => l.placeTown,
  PlaceKind.landmark => l.placeLandmark,
  PlaceKind.cave => l.placeCave,
  PlaceKind.forest => l.placeForest,
  PlaceKind.mountain => l.placeMountain,
  PlaceKind.tower => l.placeTower,
  PlaceKind.lake => l.placeLake,
};

Future<void> showPlaceSheet(
  BuildContext context,
  String placeId, {
  required ValueChanged<MapPick> onPick,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _PlaceSheet(placeId: placeId, onPick: onPick),
);

Future<void> showRouteSheet(BuildContext context, String routeId) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _RouteSheet(routeId: routeId),
    );

/// Encounters logged at a place (matched by name), newest first.
class _EncountersHere extends ConsumerWidget {
  const _EncountersHere(this.name);

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final here = [
      for (final e
          in ref.watch(encountersProvider).value ?? const <Encounter>[])
        if (e.place.trim().toLowerCase() == name.trim().toLowerCase()) e,
    ];
    if (here.isEmpty) return const SizedBox.shrink();
    final day = DateFormat.yMMMd(context.lang);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(l.mapMetHere, style: text.titleSmall),
        for (final e in here) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(outcomeIcon(e.outcome), size: 16),
              const SizedBox(width: 6),
              Text(
                '${day.format(e.at)} · ${outcomeLabel(l, e.outcome)}',
                style: text.labelMedium,
              ),
            ],
          ),
          if (e.speciesKeys.isNotEmpty) ...[
            const SizedBox(height: 4),
            SpeciesChips(e.speciesKeys),
          ],
        ],
      ],
    );
  }
}

class _PlaceSheet extends ConsumerWidget {
  const _PlaceSheet({required this.placeId, required this.onPick});

  final String placeId;
  final ValueChanged<MapPick> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final map = ref.watch(regionMapProvider).value ?? RegionMap();
    final place = map.placeById(placeId);
    if (place == null) return const SizedBox(height: 120);
    final isDm = ref.watch(isDmProvider);
    final players = ref.watch(playersProvider);
    final cid = ref.read(currentCampaignIdProvider);
    final repo = ref.read(regionRepositoryProvider);
    final markers = [
      for (final m in map.markers)
        if (m.placeId == place.id) m,
    ];

    Future<void> move(List<String> group) async {
      if (cid == null) return;
      await repo.moveParty(
        cid,
        placeId: place.id,
        group: group,
        playerUids: [for (final p in players) p.uid],
        map: map,
      );
    }

    void pick(MapPick p) {
      Navigator.pop(context);
      onPick(p);
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(placeIcon(place.kind)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(place.name, style: text.titleLarge),
                      Text(
                        placeKindLabel(l, place.kind),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (place.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(place.description),
            ],
            if (markers.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final m in markers)
                Row(
                  children: [
                    const Icon(Icons.catching_pokemon, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isDm
                            ? l.mapGroupHere(
                                audienceLabel(l, m.audience, players),
                              )
                            : l.mapYouAreHere,
                        style: text.labelLarge,
                      ),
                    ),
                  ],
                ),
            ],
            _EncountersHere(place.name),
            if (isDm && cid != null) ...[
              const SizedBox(height: 16),
              AudienceChip(
                audience: place.audience,
                allowNobody: true,
                onChanged: (a) => repo.setPlaceAudience(cid, place, a, map),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => move(Audience.all),
                    icon: const Icon(Icons.groups_outlined),
                    label: Text(l.mapMoveParty),
                  ),
                  OutlinedButton.icon(
                    onPressed: players.isEmpty
                        ? null
                        : () async {
                            final group = await showAudiencePicker(
                              context,
                              current: const [],
                              players: players,
                            );
                            if (group != null) await move(group);
                          },
                    icon: const Icon(Icons.call_split),
                    label: Text(l.mapMoveSome),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showPlaceEditor(context, place),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l.edit),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => pick(MovePlacePick(place.id)),
                    icon: const Icon(Icons.open_with),
                    label: Text(l.mapMovePlace),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => pick(BuildRoutePick(place.id)),
                    icon: const Icon(Icons.route_outlined),
                    label: Text(l.mapBuildRoute),
                  ),
                  if (markers.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () =>
                          repo.clearParty(cid, RegionMap(markers: markers)),
                      icon: const Icon(Icons.location_off_outlined),
                      label: Text(l.mapRemoveParty),
                    ),
                  TextButton.icon(
                    onPressed: () async {
                      final ok = await _confirmDelete(context, place.name);
                      if (ok && context.mounted) {
                        Navigator.pop(context);
                        await repo.deletePlace(cid, place.id, map);
                      }
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l.delete),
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

Future<bool> _confirmDelete(BuildContext context, String name) async {
  final l = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.mapDeleteTitle(name)),
          content: Text(l.mapDeleteBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.delete),
            ),
          ],
        ),
      ) ??
      false;
}

class _RouteSheet extends ConsumerWidget {
  const _RouteSheet({required this.routeId});

  final String routeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final map = ref.watch(regionMapProvider).value ?? RegionMap();
    final route = map.routes.where((r) => r.id == routeId).firstOrNull;
    if (route == null) return const SizedBox(height: 120);
    final isDm = ref.watch(isDmProvider);
    final cid = ref.read(currentCampaignIdProvider);
    final repo = ref.read(regionRepositoryProvider);
    final ends = [
      map.placeById(route.fromId)?.name ?? '???',
      map.placeById(route.toId)?.name ?? '???',
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.route_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        route.name.isEmpty ? l.mapRoute : route.name,
                        style: text.titleLarge,
                      ),
                      Text(ends.join(' ↔ '), style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            if (route.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(route.description),
            ],
            if (route.name.isNotEmpty) _EncountersHere(route.name),
            if (isDm && cid != null) ...[
              const SizedBox(height: 16),
              AudienceChip(
                audience: route.audience,
                allowNobody: true,
                onChanged: (a) =>
                    repo.saveRoute(cid, route.copyWith(audience: a)),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => showRouteEditor(context, route),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l.edit),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => repo.saveRoute(
                      cid,
                      route.copyWith(horizontalFirst: !route.horizontalFirst),
                    ),
                    icon: const Icon(Icons.turn_right),
                    label: Text(l.mapFlipRoute),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final ok = await _confirmDelete(
                        context,
                        route.name.isEmpty ? l.mapRoute : route.name,
                      );
                      if (ok && context.mounted) {
                        Navigator.pop(context);
                        await repo.deleteRoute(cid, route.id);
                      }
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l.delete),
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

/// DM: create ([place.id] empty) or edit a place.
Future<void> showPlaceEditor(BuildContext context, MapPlace place) =>
    showDialog<void>(
      context: context,
      builder: (context) => _PlaceEditor(initial: place),
    );

bool _sameAudience(List<String> a, List<String> b) =>
    a.length == b.length && a.every(b.contains);

class _PlaceEditor extends ConsumerStatefulWidget {
  const _PlaceEditor({required this.initial});

  final MapPlace initial;

  @override
  ConsumerState<_PlaceEditor> createState() => _PlaceEditorState();
}

class _PlaceEditorState extends ConsumerState<_PlaceEditor> {
  late final _name = TextEditingController(text: widget.initial.name);
  late final _description = TextEditingController(
    text: widget.initial.description,
  );
  late var _kind = widget.initial.kind;
  late var _audience = widget.initial.audience;
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null || _name.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(regionRepositoryProvider);
      final saved = widget.initial.copyWith(
        name: _name.text,
        kind: _kind,
        description: _description.text,
      );
      await repo.savePlace(cid, saved);
      if (!_sameAudience(_audience, widget.initial.audience)) {
        final map = ref.read(regionMapProvider).value ?? RegionMap();
        await repo.setPlaceAudience(cid, saved, _audience, map);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).saveFailed('$e')),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.initial.id.isEmpty ? l.mapNewPlace : l.mapEditPlace),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                autofocus: widget.initial.id.isEmpty,
                decoration: InputDecoration(labelText: l.mapPlaceName),
                maxLength: 60,
                onChanged: (_) => setState(() {}),
              ),
              DropdownButtonFormField<PlaceKind>(
                isExpanded: true,
                initialValue: _kind,
                decoration: InputDecoration(labelText: l.mapPlaceKind),
                items: [
                  for (final k in PlaceKind.values)
                    DropdownMenuItem(
                      value: k,
                      child: Row(
                        children: [
                          Icon(placeIcon(k), size: 18),
                          const SizedBox(width: 8),
                          Flexible(child: Text(placeKindLabel(l, k))),
                        ],
                      ),
                    ),
                ],
                onChanged: (k) => setState(() => _kind = k ?? _kind),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _description,
                decoration: InputDecoration(labelText: l.description),
                minLines: 1,
                maxLines: 5,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: AudienceChip(
                  audience: _audience,
                  allowNobody: true,
                  onChanged: (a) => setState(() => _audience = a),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: _saving || _name.text.trim().isEmpty ? null : _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// DM: name a new route or edit one.
Future<void> showRouteEditor(BuildContext context, MapRoute route) =>
    showDialog<void>(
      context: context,
      builder: (context) => _RouteEditor(initial: route),
    );

class _RouteEditor extends ConsumerStatefulWidget {
  const _RouteEditor({required this.initial});

  final MapRoute initial;

  @override
  ConsumerState<_RouteEditor> createState() => _RouteEditorState();
}

class _RouteEditorState extends ConsumerState<_RouteEditor> {
  late final _name = TextEditingController(text: widget.initial.name);
  late final _description = TextEditingController(
    text: widget.initial.description,
  );
  late var _audience = widget.initial.audience;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null) return;
    await ref
        .read(regionRepositoryProvider)
        .saveRoute(
          cid,
          widget.initial.copyWith(
            name: _name.text,
            description: _description.text,
            audience: _audience,
          ),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.initial.id.isEmpty ? l.mapNewRoute : l.mapEditRoute),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l.mapRouteName,
                  hintText: l.mapRouteNameHint,
                ),
                maxLength: 60,
              ),
              TextField(
                controller: _description,
                decoration: InputDecoration(labelText: l.description),
                minLines: 1,
                maxLines: 5,
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: AudienceChip(
                  audience: _audience,
                  allowNobody: true,
                  onChanged: (a) => setState(() => _audience = a),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}
