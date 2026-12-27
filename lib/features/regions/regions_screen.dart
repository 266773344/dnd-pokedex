import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dialogs.dart';
import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/repositories/dex_region_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'region_field.dart';

/// DM-only: create, rename and delete regions for custom Pokémon.
class RegionsScreen extends ConsumerWidget {
  const RegionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cid = ref.watch(currentCampaignIdProvider);
    final regions = ref.watch(customRegionsProvider);
    final species = ref.watch(customSpeciesProvider);
    final repo = ref.watch(dexRegionRepositoryProvider);
    if (cid == null || !ref.watch(isDmProvider)) {
      return Scaffold(appBar: AppBar(title: Text(l.regions)));
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.regions)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => createRegion(context, ref),
        icon: const Icon(Icons.add),
        label: Text(l.newRegion),
      ),
      body: switch (regions) {
        AsyncValue(:final value?) when value.isEmpty => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(l.noCustomRegions, textAlign: TextAlign.center),
          ),
        ),
        AsyncValue(:final value?) => ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            for (final r in value)
              ListTile(
                leading: const Icon(Icons.map_outlined),
                title: Text(r.name(context.lang)),
                subtitle: Text(
                  l.regionPokemonCount(
                    species.where((s) => s.region == r.id).length,
                  ),
                ),
                onTap: () async {
                  final name = await promptText(
                    context,
                    label: l.regionName,
                    initial: r.name(context.lang),
                    maxLength: DexRegionRepository.maxNameLength,
                  );
                  if (name != null && context.mounted) {
                    await runSaving(
                      context,
                      () => repo.rename(cid, r.id, name),
                    );
                  }
                },
                trailing: IconButton(
                  tooltip: l.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final ok = await confirmAction(
                      context,
                      l.deleteRegionConfirm(r.name(context.lang)),
                      action: l.delete,
                    );
                    if (ok && context.mounted) {
                      await runSaving(context, () => repo.delete(cid, r.id));
                    }
                  },
                ),
              ),
          ],
        ),
        AsyncValue(:final error?) => Center(child: Text('$error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
