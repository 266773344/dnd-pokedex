import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../core/responsive/breakpoints.dart';
import '../../data/models/species.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'dex_detail_screen.dart';
import 'dex_filter.dart';
import 'widgets/species_artwork.dart';
import 'widgets/type_chip.dart';

/// The Pokédex list. On expanded screens it shows [selectedKey]'s details
/// next to the grid.
class DexScreen extends ConsumerWidget {
  const DexScreen({super.key, this.selectedKey});

  final String? selectedKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final expanded = WindowSize.of(context).isExpanded;

    final list = _DexList(selectedKey: expanded ? selectedKey : null);
    if (!expanded) return Scaffold(body: list);

    return Scaffold(
      body: Row(
        children: [
          Expanded(flex: 5, child: list),
          const VerticalDivider(width: 1),
          Expanded(
            flex: 4,
            child: selectedKey == null
                ? Center(
                    child: Text(
                      l.selectPokemon,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  )
                : SafeArea(
                    left: false,
                    child: DexDetailView(
                      key: ValueKey(selectedKey),
                      speciesKey: selectedKey!,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DexList extends ConsumerWidget {
  const _DexList({this.selectedKey});

  final String? selectedKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final speciesAsync = ref.watch(filteredSpeciesProvider);

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          snap: true,
          automaticallyImplyLeading: false,
          title: Text(l.appTitle),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(112),
            child: _FilterBar(),
          ),
        ),
        ...speciesAsync.when(
          loading: () => [
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (e, _) => [
            SliverFillRemaining(child: Center(child: Text('$e'))),
          ],
          data: (species) => [
            if (species.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: Text(l.noResults)),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(12),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 180,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: species.length,
                  itemBuilder: (context, i) => _SpeciesTile(
                    species: species[i],
                    selected: species[i].key == selectedKey,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _FilterBar extends ConsumerStatefulWidget {
  const _FilterBar();

  @override
  ConsumerState<_FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends ConsumerState<_FilterBar> {
  late final _controller = TextEditingController(
    text: ref.read(dexFilterProvider).query,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final filter = ref.watch(dexFilterProvider);
    final types = ref.watch(catalogProvider).value?.typeChart.types ?? [];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SearchBar(
            controller: _controller,
            hintText: l.searchHint,
            leading: const Icon(Icons.search),
            elevation: const WidgetStatePropertyAll(0),
            trailing: [
              if (filter.query.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _controller.clear();
                    ref.read(dexFilterProvider.notifier).setQuery('');
                  },
                ),
            ],
            onChanged: ref.read(dexFilterProvider.notifier).setQuery,
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(l.allTypes),
                  selected: filter.type == null,
                  onSelected: (_) =>
                      ref.read(dexFilterProvider.notifier).setType(null),
                ),
              ),
              for (final t in types)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(t.name(context.lang)),
                    selected: filter.type == t.id,
                    selectedColor: typeColor(t.id),
                    labelStyle: filter.type == t.id
                        ? TextStyle(color: onColor(typeColor(t.id)))
                        : null,
                    onSelected: (sel) => ref
                        .read(dexFilterProvider.notifier)
                        .setType(sel ? t.id : null),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpeciesTile extends StatelessWidget {
  const _SpeciesTile({required this.species, required this.selected});

  final Species species;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final tint = typeColor(species.types.first);

    return Card.filled(
      clipBehavior: Clip.antiAlias,
      color: selected
          ? scheme.primaryContainer
          : Color.alphaBlend(
              tint.withValues(alpha: 0.12),
              scheme.surfaceContainerHighest,
            ),
      child: InkWell(
        onTap: () => context.go('/dex/${species.key}'),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '#${species.number.toString().padLeft(4, '0')}',
                style: text.labelSmall?.copyWith(color: scheme.outline),
              ),
              Expanded(child: SpeciesArtwork(species)),
              Text(
                species.name(context.lang),
                style: text.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                children: [
                  for (final t in species.types) TypeChip(t, dense: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
