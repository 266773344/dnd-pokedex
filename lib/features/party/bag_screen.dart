import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dialogs.dart';
import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/repositories/party_repository.dart';
import '../../data/repositories/srd_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../srd/item_tile.dart';
import '../srd/items_screen.dart';
import 'party_common.dart';

/// A trainer's items. The DM and the trainer can add and use them.
class BagScreen extends ConsumerWidget {
  const BagScreen({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final cid = ref.watch(currentCampaignIdProvider);
    final bags = ref.watch(bagsProvider);
    final srd = ref.watch(srdProvider).value;
    final canEdit = ref.watch(canEditTrainerProvider(uid));
    final bag = bags.value?[uid] ?? const <String, int>{};
    final items = [
      if (srd != null)
        for (final MapEntry(:key, :value) in bag.entries)
          if (srd.item(key) case final item?) (item, value),
    ]..sort((a, b) => a.$1.name(lang).compareTo(b.$1.name(lang)));

    Future<void> change(String itemId, int delta) => runSaving(
      context,
      () => ref
          .read(partyRepositoryProvider)
          .changeItem(
            cid!,
            uid,
            itemId,
            delta: delta,
            // Not the count from when the picker was opened.
            current: ref.read(bagsProvider).value?[uid]?[itemId] ?? 0,
          ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('${l.bag} · ${ref.trainerName(context, uid)}'),
      ),
      floatingActionButton: canEdit && cid != null && bags.hasValue
          ? FloatingActionButton.extended(
              heroTag: null,
              onPressed: () async {
                final item = await pickItem(context);
                if (item != null && context.mounted) await change(item.id, 1);
              },
              icon: const Icon(Icons.add),
              label: Text(l.addItem),
            )
          : null,
      body: bags.hasError
          ? Center(child: Text(l.teamLoadFailed('${bags.error}')))
          : !bags.hasValue || srd == null
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
          ? Center(child: Text(l.bagEmpty))
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                for (final (item, count) in items)
                  ItemTile(
                    item,
                    key: ValueKey(item.id),
                    trailing: canEdit
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: l.less,
                                onPressed: () => change(item.id, -1),
                                icon: const Icon(Icons.remove),
                              ),
                              Text('$count'),
                              IconButton(
                                tooltip: l.more,
                                onPressed: () => change(item.id, 1),
                                icon: const Icon(Icons.add),
                              ),
                            ],
                          )
                        : Text('× $count'),
                  ),
              ],
            ),
    );
  }
}
