import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/media_cache.dart';
import '../../../data/models/species.dart';

/// Set to false (e.g. in widget tests) to render placeholders instead of
/// loading images from the network.
final networkImagesEnabledProvider = Provider<bool>((ref) => true);

/// Official artwork, cached on disk after the first load.
///
/// [silhouette] renders the Pokémon as a black shape, used later for species
/// the party has only seen but not yet caught.
class SpeciesArtwork extends ConsumerWidget {
  const SpeciesArtwork(
    this.species, {
    super.key,
    this.size,
    this.silhouette = false,
  });

  final Species species;
  final double? size;
  final bool silhouette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeholder = Icon(
      Icons.catching_pokemon,
      size: (size ?? 96) * 0.5,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
    if (!ref.watch(networkImagesEnabledProvider)) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: placeholder),
      );
    }
    Widget image = CachedNetworkImage(
      imageUrl: species.artworkUrl,
      cacheManager: mediaCacheManager,
      width: size,
      height: size,
      fit: BoxFit.contain,
      fadeInDuration: const Duration(milliseconds: 150),
      memCacheWidth: size == null ? null : (size! * 3).round(),
      placeholder: (_, _) => Center(child: placeholder),
      errorWidget: (_, _, _) => Center(child: placeholder),
    );
    if (silhouette) {
      image = ColorFiltered(
        colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn),
        child: image,
      );
    }
    return Hero(tag: 'art-${species.key}', child: image);
  }
}
