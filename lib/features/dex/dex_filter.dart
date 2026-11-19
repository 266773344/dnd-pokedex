import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/species.dart';
import '../../data/repositories/catalog_repository.dart';

class DexFilter {
  const DexFilter({this.query = '', this.type});

  final String query;
  final String? type;
}

class DexFilterController extends Notifier<DexFilter> {
  @override
  DexFilter build() => const DexFilter();

  void setQuery(String query) =>
      state = DexFilter(query: query, type: state.type);

  void setType(String? type) =>
      state = DexFilter(query: state.query, type: type);
}

final dexFilterProvider = NotifierProvider<DexFilterController, DexFilter>(
  DexFilterController.new,
);

/// Species matching the current filter. Name search covers all languages.
final filteredSpeciesProvider = Provider<AsyncValue<List<Species>>>((ref) {
  final filter = ref.watch(dexFilterProvider);
  return ref
      .watch(catalogProvider)
      .whenData(
        (catalog) => [
          for (final s in catalog.species)
            if ((filter.type == null || s.types.contains(filter.type)) &&
                s.matches(filter.query))
              s,
        ],
      );
});
