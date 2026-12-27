import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../core/media_cache.dart';
import '../../data/models/srd.dart';
import '../../l10n/gen/app_localizations.dart';
import '../dex/widgets/species_artwork.dart';
import 'srd_labels.dart';

class ItemSprite extends ConsumerWidget {
  const ItemSprite(this.item, {super.key});

  final SrdItem? item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const placeholder = Center(child: Icon(Icons.backpack_outlined));
    final url = item?.spriteUrl;
    return SizedBox.square(
      dimension: 36,
      child: url == null || !ref.watch(networkImagesEnabledProvider)
          ? placeholder
          : CachedNetworkImage(
              imageUrl: url,
              cacheManager: mediaCacheManager,
              fit: BoxFit.contain,
              placeholder: (_, _) => placeholder,
              errorWidget: (_, _, _) => placeholder,
            ),
    );
  }
}

/// An item with its price; tapping unfolds what it does.
class ItemTile extends StatelessWidget {
  const ItemTile(this.item, {super.key, this.trailing});

  final SrdItem item;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    return ExpansionTile(
      shape: const Border(),
      leading: ItemSprite(item),
      title: Text(item.name(lang)),
      subtitle: Text(
        [
          itemCategoryLabel(item.category, lang),
          if (item.cost case final cost?)
            pokedollars(cost, lang)
          else
            l.notForSale,
        ].join(' · '),
      ),
      trailing: trailing,
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      children: [Text(item.texts.resolve(lang) ?? '')],
    );
  }
}
