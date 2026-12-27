import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/sound_effects.dart';
import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/dex_entry.dart';
import '../../data/models/species.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../admin/dm_notes_card.dart';
import '../admin/reveal_panel.dart';
import '../srd/stat_block_section.dart';
import 'widgets/cry_buttons.dart';
import 'widgets/species_artwork.dart';
import 'widgets/type_chip.dart';

/// Full-screen detail page (phones and medium screens).
class DexDetailScreen extends ConsumerWidget {
  const DexDetailScreen({super.key, required this.speciesKey});

  final String speciesKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final species = ref.watch(dexCatalogProvider).value?.byKey(speciesKey);
    final vis = ref.watch(_visibilityProvider(speciesKey));
    return Scaffold(
      appBar: AppBar(
        title: Text(vis.listed ? species?.name(context.lang) ?? '' : '???'),
      ),
      body: DexDetailView(speciesKey: speciesKey),
    );
  }
}

final _visibilityProvider = Provider.family<DexVisibility, String>(
  (ref, key) => DexVisibility(
    entry: ref.watch(dexEntriesProvider).value?[key],
    isDm: ref.watch(isDmProvider),
  ),
);

/// The detail content, also embedded in the tablet list-detail layout.
/// Plays the scan sound once the Pokémon shows up.
class DexDetailView extends ConsumerStatefulWidget {
  const DexDetailView({super.key, required this.speciesKey});

  final String speciesKey;

  @override
  ConsumerState<DexDetailView> createState() => _DexDetailViewState();
}

class _DexDetailViewState extends ConsumerState<DexDetailView> {
  String? _scanned;

  @override
  Widget build(BuildContext context) {
    final speciesKey = widget.speciesKey;
    final l = AppLocalizations.of(context);
    final catalog = ref.watch(dexCatalogProvider).value;
    final vis = ref.watch(_visibilityProvider(speciesKey));
    final species = catalog?.byKey(speciesKey);
    if (catalog == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (species == null) return Center(child: Text(l.noResults));
    if (vis.listed && _scanned != speciesKey) {
      _scanned = speciesKey;
      ref.read(soundEffectsProvider).play(SoundEffect.scan);
    }
    if (!vis.listed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(l.notDiscoveredYet, textAlign: TextAlign.center),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Side-by-side artwork and facts when there's room (e.g. landscape).
        final wide = constraints.maxWidth >= 640;
        final art = _Header(species: species, vis: vis);
        final info = _Info(species: species, catalog: catalog, vis: vis);
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: SingleChildScrollView(child: art)),
              Expanded(child: SingleChildScrollView(child: info)),
            ],
          );
        }
        return ListView(children: [art, info]);
      },
    );
  }
}

class _Header extends StatefulWidget {
  const _Header({required this.species, required this.vis});

  final Species species;
  final DexVisibility vis;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  var _shiny = false;

  @override
  Widget build(BuildContext context) {
    final species = widget.species;
    final vis = widget.vis;
    final text = Theme.of(context).textTheme;
    final tint = typeColor(species.types.first);
    final l = AppLocalizations.of(context);
    final showArt = vis.shows(RevealField.artwork);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tint.withValues(alpha: 0.35), tint.withValues(alpha: 0)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: AspectRatio(
              aspectRatio: 1,
              child: SpeciesArtwork(
                species,
                silhouette: !showArt,
                shiny: _shiny,
              ),
            ),
          ),
          if (showArt && species.hasShiny)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilterChip(
                avatar: const Icon(Icons.auto_awesome),
                showCheckmark: false,
                label: Text(l.shiny),
                tooltip: _shiny ? l.shinyHide : l.shinyShow,
                selected: _shiny,
                onSelected: (on) => setState(() => _shiny = on),
              ),
            ),
          Text(species.displayNumber, style: text.labelLarge),
          Text(species.name(context.lang), style: text.headlineMedium),
          CryButtons(species: species, vis: vis),
          if (vis.shows(RevealField.flavor))
            if (species.genus.resolve(context.lang) case final genus?)
              Text(genus, style: text.bodyMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final t in species.types) TypeChip(t),
              if (vis.shows(RevealField.flavor) && species.legendary)
                Chip(label: Text(l.legendary)),
              if (vis.shows(RevealField.flavor) && species.mythical)
                Chip(label: Text(l.mythical)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Info extends ConsumerWidget {
  const _Info({
    required this.species,
    required this.catalog,
    required this.vis,
  });

  final Species species;
  final Catalog catalog;
  final DexVisibility vis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final lang = context.lang;
    final num = NumberFormat.decimalPattern(lang)..maximumFractionDigits = 1;

    final gender = species.genderless
        ? l.genderless
        : l.genderRatio(
            num.format((1 - species.femaleRatio) * 100),
            num.format(species.femaleRatio * 100),
          );

    final region = ref
        .watch(regionsProvider)
        .where((r) => r.id == species.region)
        .firstOrNull;
    final origin = [
      if (species.generation case final gen?) l.generation(gen),
      ?region?.name(lang),
    ].join(' · ');

    String gated(RevealField f, String value) => vis.shows(f) ? value : '???';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (vis.isDm) ...[
            RevealPanel(speciesKey: species.key, entry: vis.entry),
            const SizedBox(height: 8),
            DmNotesCard(speciesKey: species.key),
            if (species.isCustom)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => context.go('/dex/edit/${species.key}'),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l.editCustomSpecies),
                ),
              ),
            const SizedBox(height: 16),
          ],
          _Hideable(
            field: RevealField.flavor,
            vis: vis,
            child: Text(
              vis.shows(RevealField.flavor)
                  ? species.flavor.resolve(lang) ?? l.noDescription
                  : l.unknownEntry,
              style: text.bodyLarge,
            ),
          ),
          const SizedBox(height: 16),
          Card.outlined(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  _Fact(
                    l.height,
                    gated(RevealField.size, '${num.format(species.heightM)} m'),
                    hiddenForPlayers:
                        vis.isDm && !vis.playersSee(RevealField.size),
                  ),
                  _Fact(
                    l.weight,
                    gated(
                      RevealField.size,
                      '${num.format(species.weightKg)} kg',
                    ),
                    hiddenForPlayers:
                        vis.isDm && !vis.playersSee(RevealField.size),
                  ),
                  _Fact(
                    l.gender,
                    gated(RevealField.gender, gender),
                    hiddenForPlayers:
                        vis.isDm && !vis.playersSee(RevealField.gender),
                  ),
                ],
              ),
            ),
          ),
          if (species.abilities.isNotEmpty && vis.shows(RevealField.abilities))
            _Hideable(
              field: RevealField.abilities,
              vis: vis,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  Text(l.abilities, style: text.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final a in species.abilities)
                        Chip(
                          label: Text(
                            a.hidden
                                ? '${catalog.abilityName(a.id, lang)} '
                                      '(${l.hiddenAbility})'
                                : catalog.abilityName(a.id, lang),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          if (species.stats.isNotEmpty && vis.shows(RevealField.stats))
            _Hideable(
              field: RevealField.stats,
              vis: vis,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  Text(l.baseStats, style: text.titleMedium),
                  const SizedBox(height: 8),
                  _StatBars(stats: species.stats),
                ],
              ),
            ),
          if (!species.isCustom && vis.shows(RevealField.stats))
            _Hideable(
              field: RevealField.stats,
              vis: vis,
              child: StatBlockSection(species: species),
            ),
          if (origin.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(origin, style: text.labelMedium, textAlign: TextAlign.end),
          ],
        ],
      ),
    );
  }
}

/// For the DM: marks content that players can't see yet.
class _Hideable extends StatelessWidget {
  const _Hideable({
    required this.field,
    required this.vis,
    required this.child,
  });

  final RevealField field;
  final DexVisibility vis;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!vis.isDm || vis.playersSee(field)) return child;
    return Stack(
      children: [
        Opacity(opacity: 0.6, child: child),
        Positioned(
          right: 0,
          top: 0,
          child: Tooltip(
            message: AppLocalizations.of(context).hiddenFromPlayers,
            child: Icon(
              Icons.visibility_off_outlined,
              size: 18,
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.hiddenForPlayers = false});

  final String label;
  final String value;
  final bool hiddenForPlayers;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Opacity(
        opacity: hiddenForPlayers ? 0.6 : 1,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: text.labelMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (hiddenForPlayers) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.visibility_off_outlined, size: 14),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(value, style: text.titleSmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _StatBars extends StatelessWidget {
  const _StatBars({required this.stats});

  final Map<String, int> stats;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = {
      'hp': l.statHp,
      'attack': l.statAttack,
      'defense': l.statDefense,
      'special-attack': l.statSpAttack,
      'special-defense': l.statSpDefense,
      'speed': l.statSpeed,
    };
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final MapEntry(:key, :value) in labels.entries)
          if (stats[key] case final stat?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SizedBox(width: 120, child: Text(value)),
                  SizedBox(
                    width: 36,
                    child: Text('$stat', textAlign: TextAlign.end),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (stat / 200).clamp(0, 1),
                        minHeight: 8,
                        color: stat >= 100 ? scheme.primary : scheme.tertiary,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
