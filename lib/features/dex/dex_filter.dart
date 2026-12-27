import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/species.dart';

/// Status filter. `all` means "everything I can see"; `hidden` is DM-only.
enum DexStatusFilter { all, seen, caught, hidden }

class DexFilter {
  const DexFilter({
    this.query = '',
    this.type,
    this.region,
    this.status = DexStatusFilter.all,
  });

  final String query;
  final String? type;

  /// A `DexRegion.id`, or null for all regions.
  final String? region;
  final DexStatusFilter status;

  DexFilter copyWith({
    String? query,
    String? Function()? type,
    String? Function()? region,
    DexStatusFilter? status,
  }) => DexFilter(
    query: query ?? this.query,
    type: type != null ? type() : this.type,
    region: region != null ? region() : this.region,
    status: status ?? this.status,
  );
}

class DexFilterController extends Notifier<DexFilter> {
  @override
  DexFilter build() => const DexFilter();

  void setQuery(String query) => state = state.copyWith(query: query);

  void setType(String? type) => state = state.copyWith(type: () => type);

  void setRegion(String? region) =>
      state = state.copyWith(region: () => region);

  void setStatus(DexStatusFilter status) =>
      state = state.copyWith(status: status);
}

final dexFilterProvider = NotifierProvider<DexFilterController, DexFilter>(
  DexFilterController.new,
);

class DexItem {
  const DexItem(this.species, this.visibility);

  final Species species;
  final DexVisibility visibility;

  DexEntry? get entry => visibility.entry;
}

/// Pure filtering logic, separated for testing.
List<DexItem> filterDex({
  required List<Species> species,
  required Map<String, DexEntry> entries,
  required bool isDm,
  required DexFilter filter,
}) {
  final result = <DexItem>[];
  for (final s in species) {
    final vis = DexVisibility(entry: entries[s.key], isDm: isDm);
    if (!vis.listed) continue;
    final level = vis.entry?.level;
    final statusOk = switch (filter.status) {
      DexStatusFilter.all => true,
      DexStatusFilter.seen => level == DexLevel.seen,
      DexStatusFilter.caught => level == DexLevel.caught,
      DexStatusFilter.hidden => level == null,
    };
    if (!statusOk) continue;
    if (filter.type != null && !s.types.contains(filter.type)) continue;
    if (filter.region != null && s.region != filter.region) continue;
    if (!s.matches(filter.query)) continue;
    result.add(DexItem(s, vis));
  }
  return result;
}

final filteredDexProvider = Provider<AsyncValue<List<DexItem>>>((ref) {
  final filter = ref.watch(dexFilterProvider);
  final isDm = ref.watch(isDmProvider);
  final entries = ref.watch(dexEntriesProvider);
  final catalog = ref.watch(dexCatalogProvider);
  if (catalog.hasError) return AsyncError(catalog.error!, catalog.stackTrace!);
  if (entries.hasError) return AsyncError(entries.error!, entries.stackTrace!);
  final c = catalog.value;
  final e = entries.value;
  if (c == null || e == null) return const AsyncLoading();
  return AsyncData(
    filterDex(species: c.species, entries: e, isDm: isDm, filter: filter),
  );
});

/// Counts for the header: (seen only, caught).
final dexProgressProvider = Provider<(int, int)>((ref) {
  final entries = ref.watch(dexEntriesProvider).value ?? const {};
  final caught = entries.values.where((e) => e.level == DexLevel.caught).length;
  return (entries.length - caught, caught);
});
