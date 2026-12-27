import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dialogs.dart';
import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/repositories/dex_region_repository.dart';
import '../../l10n/gen/app_localizations.dart';

/// Asks for a name and creates a region; returns its id.
Future<String?> createRegion(BuildContext context, WidgetRef ref) async {
  final cid = ref.read(currentCampaignIdProvider);
  final repo = ref.read(dexRegionRepositoryProvider);
  final name = await promptText(
    context,
    label: AppLocalizations.of(context).regionName,
    maxLength: DexRegionRepository.maxNameLength,
  );
  if (name == null || cid == null || !context.mounted) return null;
  String? id;
  await runSaving(context, () async => id = await repo.add(cid, name));
  return id;
}

/// Region dropdown of the custom species editor, with a button to create a
/// new region on the spot.
class RegionField extends ConsumerWidget {
  const RegionField({super.key, required this.value, required this.onChanged});

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final regions = ref.watch(regionsProvider);
    // A deleted region, or one that's still loading, counts as none.
    final selected = regions.any((r) => r.id == value) ? value : null;
    return Row(
      children: [
        Expanded(
          child: InputDecorator(
            decoration: InputDecoration(labelText: l.region),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String?>(
                isDense: true,
                isExpanded: true,
                value: selected,
                onChanged: onChanged,
                items: [
                  DropdownMenuItem(child: Text(l.noRegion)),
                  for (final r in regions)
                    DropdownMenuItem(
                      value: r.id,
                      child: Text(r.name(context.lang)),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: l.newRegion,
          onPressed: () async {
            final id = await createRegion(context, ref);
            if (id != null && context.mounted) onChanged(id);
          },
          icon: const Icon(Icons.add_location_alt_outlined),
        ),
      ],
    );
  }
}
