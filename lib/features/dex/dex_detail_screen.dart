import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../data/models/species.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'widgets/species_artwork.dart';
import 'widgets/type_chip.dart';

/// Full-screen detail page (phones and medium screens).
class DexDetailScreen extends ConsumerWidget {
  const DexDetailScreen({super.key, required this.speciesKey});

  final String speciesKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final species = ref.watch(catalogProvider).value?.byKey(speciesKey);
    return Scaffold(
      appBar: AppBar(title: Text(species?.name(context.lang) ?? '')),
      body: DexDetailView(speciesKey: speciesKey),
    );
  }
}

/// The detail content, also embedded in the tablet list-detail layout.
class DexDetailView extends ConsumerWidget {
  const DexDetailView({super.key, required this.speciesKey});

  final String speciesKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider).value;
    final species = catalog?.byKey(speciesKey);
    if (catalog == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (species == null) {
      return Center(child: Text(AppLocalizations.of(context).noResults));
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        // Side-by-side artwork and facts when there's room (e.g. landscape).
        final wide = constraints.maxWidth >= 640;
        final art = _Header(species: species);
        final info = _Info(species: species, catalog: catalog);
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

class _Header extends StatelessWidget {
  const _Header({required this.species});

  final Species species;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tint = typeColor(species.types.first);
    final l = AppLocalizations.of(context);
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
            child: AspectRatio(aspectRatio: 1, child: SpeciesArtwork(species)),
          ),
          Text(
            '#${species.number.toString().padLeft(4, '0')}',
            style: text.labelLarge,
          ),
          Text(species.name(context.lang), style: text.headlineMedium),
          if (species.genus.resolve(context.lang) case final genus?)
            Text(genus, style: text.bodyMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final t in species.types) TypeChip(t),
              if (species.legendary) Chip(label: Text(l.legendary)),
              if (species.mythical) Chip(label: Text(l.mythical)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.species, required this.catalog});

  final Species species;
  final Catalog catalog;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final lang = context.lang;
    final num = NumberFormat.decimalPattern(lang)..maximumFractionDigits = 1;
    final pct = NumberFormat.decimalPattern(lang)..maximumFractionDigits = 1;

    final gender = species.genderless
        ? l.genderless
        : l.genderRatio(
            pct.format((1 - species.femaleRatio) * 100),
            pct.format(species.femaleRatio * 100),
          );

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            species.flavor.resolve(lang) ?? l.noDescription,
            style: text.bodyLarge,
          ),
          const SizedBox(height: 16),
          Card.outlined(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  _Fact(l.height, '${num.format(species.heightM)} m'),
                  _Fact(l.weight, '${num.format(species.weightKg)} kg'),
                  _Fact(l.gender, gender),
                ],
              ),
            ),
          ),
          if (species.abilities.isNotEmpty) ...[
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
          if (species.stats.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(l.baseStats, style: text.titleMedium),
            const SizedBox(height: 8),
            _StatBars(stats: species.stats),
          ],
          if (species.generation != null) ...[
            const SizedBox(height: 16),
            Text(
              l.generation(species.generation!),
              style: text.labelMedium,
              textAlign: TextAlign.end,
            ),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(label, style: text.labelMedium),
          const SizedBox(height: 4),
          Text(value, style: text.titleSmall, textAlign: TextAlign.center),
        ],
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
