import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/party.dart';
import '../../data/models/region.dart';
import '../../data/repositories/region_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../admin/audience_picker.dart';
import '../party/encounter_log_screen.dart';

Future<void> showPlaceSheet(BuildContext context, String placeId) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _PlaceSheet(placeId: placeId),
    );

/// Encounters logged at a place (matched by name), newest first.
class _EncountersHere extends ConsumerWidget {
  const _EncountersHere(this.place);

  final MapPlace place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final here = [
      for (final e
          in ref.watch(encountersProvider).value ?? const <Encounter>[])
        if (place.isNamed(e.place)) e,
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
  const _PlaceSheet({required this.placeId});

  final String placeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final map = ref.watch(regionMapProvider).value ?? const RegionMap();
    final place = map.placeById(placeId);
    if (place == null) return const SizedBox(height: 120);
    final isDm = ref.watch(isDmProvider);
    final cid = ref.read(currentCampaignIdProvider);
    final repo = ref.read(regionRepositoryProvider);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.place_outlined),
                const SizedBox(width: 12),
                Expanded(child: Text(place.name, style: text.titleLarge)),
              ],
            ),
            if (place.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(place.description),
            ],
            _EncountersHere(place),
            if (isDm && cid != null) ...[
              const SizedBox(height: 16),
              AudienceChip(
                audience: place.audience,
                allowNobody: true,
                onChanged: (a) => repo.setPlaceAudience(cid, place.id, a),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => showPlaceEditor(context, place),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l.edit),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final ok = await _confirmDelete(context, place.name);
                      if (ok && context.mounted) {
                        Navigator.pop(context);
                        await repo.deletePlace(cid, place.id);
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

/// DM: name a new spot ([place.id] empty) or edit one.
Future<void> showPlaceEditor(BuildContext context, MapPlace place) =>
    showDialog<void>(
      context: context,
      builder: (context) => _PlaceEditor(initial: place),
    );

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
      await ref
          .read(regionRepositoryProvider)
          .savePlace(
            cid,
            widget.initial.copyWith(
              name: _name.text,
              description: _description.text,
              audience: _audience,
            ),
          );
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
                onSubmitted: (_) => _save(),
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
        FilledButton(
          onPressed: _saving || _name.text.trim().isEmpty ? null : _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}
