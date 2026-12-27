import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../data/models/srd.dart';
import '../../data/repositories/srd_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'item_tile.dart';
import 'srd_labels.dart';

/// Lets the user choose an item; null when they go back.
Future<SrdItem?> pickItem(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push<SrdItem>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) =>
            ItemsScreen(onPick: (item) => Navigator.pop(context, item)),
      ),
    );

/// All items with search and categories; with [onPick] it's a picker.
class ItemsScreen extends ConsumerStatefulWidget {
  const ItemsScreen({super.key, this.onPick});

  final ValueChanged<SrdItem>? onPick;

  @override
  ConsumerState<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends ConsumerState<ItemsScreen> {
  var _query = '';
  String? _category;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final srd = ref.watch(srdProvider);
    final all = srd.value?.items ?? const <SrdItem>[];
    final categories = {for (final i in all) i.category};
    final items = [
      for (final i in all)
        if ((_category == null || i.category == _category) && i.matches(_query))
          i,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(widget.onPick == null ? l.items : l.addItem)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SearchBar(
              hintText: l.searchItems,
              leading: const Icon(Icons.search),
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final c in [null, ...categories])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        c == null
                            ? l.allCategories
                            : itemCategoryLabel(c, lang),
                      ),
                      selected: _category == c,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: switch (srd) {
              AsyncValue(:final error?) => Center(child: Text('$error')),
              AsyncValue(hasValue: false) => const Center(
                child: CircularProgressIndicator(),
              ),
              _ when items.isEmpty => Center(child: Text(l.nothingFound)),
              _ => ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, i) => ItemTile(
                  items[i],
                  key: ValueKey(items[i].id),
                  trailing: switch (widget.onPick) {
                    final onPick? => IconButton.filledTonal(
                      tooltip: l.add,
                      onPressed: () => onPick(items[i]),
                      icon: const Icon(Icons.add),
                    ),
                    null => null,
                  },
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}
