import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/species.dart';
import '../../l10n/gen/app_localizations.dart';
import '../dex/dex_filter.dart';
import '../dex/widgets/species_artwork.dart';
import '../dex/widgets/type_chip.dart';

/// Lets the user choose a species: any for the DM, discovered ones for
/// players. Null when they go back.
Future<Species?> pickSpecies(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push<Species>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const _SpeciesPicker(),
      ),
    );

class _SpeciesPicker extends ConsumerStatefulWidget {
  const _SpeciesPicker();

  @override
  ConsumerState<_SpeciesPicker> createState() => _SpeciesPickerState();
}

class _SpeciesPickerState extends ConsumerState<_SpeciesPicker> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = filterDex(
      species: ref.watch(dexCatalogProvider).value?.species ?? const [],
      entries: ref.watch(dexEntriesProvider).value ?? const {},
      isDm: ref.watch(isDmProvider),
      filter: DexFilter(query: _query),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.choosePokemon)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: SearchBar(
              hintText: l.searchHint,
              leading: const Icon(Icons.search),
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(child: Text(l.noResults))
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final DexItem(:species, :visibility) = items[i];
                      return ListTile(
                        key: ValueKey(species.key),
                        leading: SpeciesArtwork(
                          species,
                          size: 48,
                          silhouette: !visibility.shows(RevealField.artwork),
                          heroTag: 'pick-${species.key}',
                        ),
                        title: Text(species.name(context.lang)),
                        subtitle: Text(species.displayNumber),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            for (final t in species.types)
                              TypeChip(t, dense: true),
                          ],
                        ),
                        onTap: () => Navigator.pop(context, species),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
