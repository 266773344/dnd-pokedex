import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/locale.dart';
import '../../../core/session.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../dex_filter.dart';

/// Shows the active region filter and opens the list to change it.
class RegionFilterChip extends ConsumerWidget {
  const RegionFilterChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final selected = ref.watch(dexFilterProvider.select((f) => f.region));
    final region = ref
        .watch(regionsProvider)
        .where((r) => r.id == selected)
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        avatar: const Icon(Icons.map_outlined),
        showCheckmark: false,
        selected: selected != null,
        label: Text(region?.name(context.lang) ?? l.region),
        onSelected: (_) => showModalBottomSheet<void>(
          context: context,
          useRootNavigator: true,
          isScrollControlled: true,
          showDragHandle: true,
          useSafeArea: true,
          builder: (_) => const _RegionSheet(),
        ),
      ),
    );
  }
}

class _RegionSheet extends ConsumerWidget {
  const _RegionSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final isDm = ref.watch(isDmProvider);
    // Players shouldn't learn about a region before meeting its Pokémon.
    final known = {for (final s in ref.watch(customSpeciesProvider)) ?s.region};
    final regions = [
      for (final r in ref.watch(regionsProvider))
        if (!r.isCustom || isDm || known.contains(r.id)) r,
    ];
    return RadioGroup<String?>(
      groupValue: ref.watch(dexFilterProvider).region,
      onChanged: (id) {
        ref.read(dexFilterProvider.notifier).setRegion(id);
        Navigator.pop(context);
      },
      child: ListView(
        shrinkWrap: true,
        children: [
          RadioListTile<String?>(value: null, title: Text(l.allRegions)),
          for (final r in regions)
            RadioListTile<String?>(
              value: r.id,
              title: Text(r.name(context.lang)),
            ),
          if (isDm)
            ListTile(
              leading: const Icon(Icons.edit_location_alt_outlined),
              title: Text(l.manageRegions),
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.pop(context);
                router.go('/settings/regions');
              },
            ),
        ],
      ),
    );
  }
}
