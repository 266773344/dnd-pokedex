import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../data/models/dex_entry.dart';
import '../../data/repositories/dex_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'audience_picker.dart';

String revealFieldLabel(AppLocalizations l, RevealField f) => switch (f) {
  RevealField.artwork => l.fieldArtwork,
  RevealField.flavor => l.fieldFlavor,
  RevealField.size => l.fieldSize,
  RevealField.gender => l.fieldGender,
  RevealField.abilities => l.fieldAbilities,
  RevealField.stats => l.fieldStats,
  RevealField.cry => l.fieldCry,
};

/// DM controls on the detail page: hide / seen / caught, plus individual
/// details to unlock for "seen" species.
class RevealPanel extends ConsumerWidget {
  const RevealPanel({super.key, required this.speciesKey, required this.entry});

  final String speciesKey;
  final DexEntry? entry;

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).saveFailed('$e'))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cid = ref.watch(currentCampaignIdProvider);
    DexRepository repo() => ref.read(dexRepositoryProvider);
    if (cid == null) return const SizedBox.shrink();
    final level = entry?.level;

    return Card.filled(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.shield_outlined, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l.revealTitle,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: 0,
                  icon: const Icon(Icons.visibility_off_outlined),
                  label: Text(l.statusHidden),
                ),
                ButtonSegment(
                  value: 1,
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(l.statusSeen),
                ),
                ButtonSegment(
                  value: 2,
                  icon: const Icon(Icons.catching_pokemon),
                  label: Text(l.statusCaught),
                ),
              ],
              selected: {level?.value ?? 0},
              onSelectionChanged: (sel) => _run(
                context,
                () => repo().setLevel(
                  cid,
                  speciesKey,
                  DexLevel.fromValue(sel.first),
                  current: entry,
                ),
              ),
            ),
            if (entry case final e?) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: AudienceChip(
                  audience: e.audience,
                  onChanged: (a) => _run(
                    context,
                    () => repo().setAudience(cid, speciesKey, a),
                  ),
                ),
              ),
            ],
            if (level == DexLevel.seen) ...[
              const SizedBox(height: 12),
              Text(
                l.revealFieldsHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final f in RevealField.values)
                    FilterChip(
                      label: Text(revealFieldLabel(l, f)),
                      selected: entry!.fields.contains(f),
                      onSelected: (on) => _run(
                        context,
                        () => repo().setFields(cid, speciesKey, {
                          ...entry!.fields.where((x) => x != f),
                          if (on) f,
                        }),
                      ),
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
