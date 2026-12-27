import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/media_cache.dart';
import '../../../data/models/species.dart';
import '../../../data/models/srd.dart';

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
    this.shiny = false,
    this.form,
    this.heroTag,
    this.hero = true,
  });

  final Species species;
  final double? size;
  final bool silhouette;

  /// Shows the shiny variant (the regular one if there's none).
  final bool shiny;

  /// An alternate form to show instead of the species' default one.
  final StatBlock? form;

  /// Needed where the same species can appear twice on a page.
  final Object? heroTag;

  /// Off where a species can appear more than once on a screen.
  final bool hero;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeholder = Icon(
      Icons.catching_pokemon,
      size: (size ?? 96) * 0.5,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
    final customImage = shiny
        ? species.shinyBytes ?? species.imageBytes
        : species.imageBytes;
    if (customImage case final bytes?) {
      // Only PNGs (transparency) make a recognisable silhouette; for other
      // formats show the placeholder shape instead of a black square.
      if (silhouette && !_isPng(bytes)) {
        return SizedBox(
          width: size,
          height: size,
          child: Center(child: placeholder),
        );
      }
      return _wrap(
        Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => Center(child: placeholder),
        ),
      );
    }
    final url =
        form?.artworkUrl(shiny: shiny) ??
        (shiny ? species.shinyArtworkUrl : null) ??
        species.artworkUrl;
    if (url == null || !ref.watch(networkImagesEnabledProvider)) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: placeholder),
      );
    }
    final image = CachedNetworkImage(
      imageUrl: url,
      cacheManager: mediaCacheManager,
      width: size,
      height: size,
      fit: BoxFit.contain,
      fadeInDuration: const Duration(milliseconds: 150),
      memCacheWidth: size == null ? null : (size! * 3).round(),
      placeholder: (_, _) => Center(child: placeholder),
      errorWidget: (_, _, _) => Center(child: placeholder),
    );
    return _wrap(image);
  }

  Widget _wrap(Widget image) {
    final shaped = silhouette
        ? ColorFiltered(
            colorFilter: const ColorFilter.mode(Colors.black, BlendMode.srcIn),
            child: image,
          )
        : image;
    return hero
        ? Hero(tag: heroTag ?? 'art-${species.key}', child: shaped)
        : shaped;
  }

  static bool _isPng(List<int> b) =>
      b.length > 4 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47;
}
