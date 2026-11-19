import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../data/models/dm_notes.dart';
import '../../data/repositories/custom_species_repository.dart';
import '../../l10n/gen/app_localizations.dart';

String dmNotesLabel(AppLocalizations l, String field) => switch (field) {
  'hp' => l.dndHp,
  'ac' => l.dndAc,
  'cr' => l.dndCr,
  'speed' => l.dndSpeed,
  'attacks' => l.dndAttacks,
  _ => l.dmNotes,
};

/// DM-only card on the detail page: private notes and a D&D stat block.
class DmNotesCard extends ConsumerWidget {
  const DmNotesCard({super.key, required this.speciesKey});

  final String speciesKey;

  Future<void> _edit(BuildContext context, WidgetRef ref, DmNotes notes) async {
    final l = AppLocalizations.of(context);
    final result = await showDialog<DmNotes>(
      context: context,
      builder: (context) => _DmNotesDialog(initial: notes),
    );
    final cid = ref.read(currentCampaignIdProvider);
    if (result == null || cid == null) return;
    try {
      await ref
          .read(customSpeciesRepositoryProvider)
          .saveNotes(cid, speciesKey, result);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.saveFailed('$e'))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final notes = ref.watch(dmNotesProvider(speciesKey)).value;
    if (notes == null) return const SizedBox.shrink();
    final stats = [
      for (final f in const ['hp', 'ac', 'cr', 'speed'])
        if (notes[f].isNotEmpty) (dmNotesLabel(l, f), notes[f]),
    ];

    return Card.outlined(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _edit(context, ref, notes),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.lock_outline, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text(l.dmNotesTitle, style: text.titleSmall)),
                  const Icon(Icons.edit_outlined, size: 18),
                ],
              ),
              if (notes.isEmpty) ...[
                const SizedBox(height: 4),
                Text(l.dmNotesEmpty, style: text.bodySmall),
              ],
              if (stats.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    for (final (label, value) in stats)
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '$label ', style: text.labelMedium),
                            TextSpan(text: value, style: text.titleSmall),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
              if (notes.attacks.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(l.dndAttacks, style: text.labelMedium),
                Text(notes.attacks),
              ],
              if (notes.notes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(notes.notes),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DmNotesDialog extends StatefulWidget {
  const _DmNotesDialog({required this.initial});

  final DmNotes initial;

  @override
  State<_DmNotesDialog> createState() => _DmNotesDialogState();
}

class _DmNotesDialogState extends State<_DmNotesDialog> {
  late final _c = {
    for (final f in DmNotes.fieldNames)
      f: TextEditingController(text: widget.initial[f]),
  };

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget field(String f, {int lines = 1, double? width}) => SizedBox(
      width: width,
      child: TextField(
        controller: _c[f],
        decoration: InputDecoration(labelText: dmNotesLabel(l, f)),
        minLines: lines,
        maxLines: lines == 1 ? 1 : 8,
      ),
    );

    return AlertDialog(
      title: Text(l.dmNotesTitle),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 12,
                children: [
                  for (final f in const ['hp', 'ac', 'cr', 'speed'])
                    field(f, width: 100),
                ],
              ),
              const SizedBox(height: 8),
              field('attacks', lines: 2),
              const SizedBox(height: 8),
              field('notes', lines: 3),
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
          onPressed: () => Navigator.pop(
            context,
            DmNotes(
              hp: _c['hp']!.text,
              ac: _c['ac']!.text,
              cr: _c['cr']!.text,
              speed: _c['speed']!.text,
              attacks: _c['attacks']!.text,
              notes: _c['notes']!.text,
            ),
          ),
          child: Text(l.save),
        ),
      ],
    );
  }
}
