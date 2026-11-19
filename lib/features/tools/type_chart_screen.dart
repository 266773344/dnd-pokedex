import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../data/models/poke_type.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../dex/widgets/type_chip.dart';

class TypeChartScreen extends ConsumerStatefulWidget {
  const TypeChartScreen({super.key});

  @override
  ConsumerState<TypeChartScreen> createState() => _TypeChartScreenState();
}

class _TypeChartScreenState extends ConsumerState<TypeChartScreen> {
  final _defending = <String>[];

  void _toggle(String id) => setState(() {
    if (_defending.remove(id)) return;
    if (_defending.length == 2) _defending.removeAt(0);
    _defending.add(id);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final chart = ref.watch(catalogProvider).value?.typeChart;
    return Scaffold(
      appBar: AppBar(title: Text(l.typeChart)),
      body: chart == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  l.defenderCalc,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(l.defenderCalcHint),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in chart.types)
                      FilterChip(
                        label: Text(t.name(context.lang)),
                        selected: _defending.contains(t.id),
                        selectedColor: typeColor(t.id),
                        showCheckmark: false,
                        labelStyle: _defending.contains(t.id)
                            ? TextStyle(color: onColor(typeColor(t.id)))
                            : null,
                        onSelected: (_) => _toggle(t.id),
                      ),
                  ],
                ),
                if (_defending.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _DefenderResult(chart: chart, defending: _defending),
                ],
                const SizedBox(height: 24),
                Text(
                  l.attackerVsDefender,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                _Matrix(chart: chart),
              ],
            ),
    );
  }
}

class _DefenderResult extends StatelessWidget {
  const _DefenderResult({required this.chart, required this.defending});

  final TypeChart chart;
  final List<String> defending;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final profile = chart.defensiveProfile(defending);
    Widget group(String title, bool Function(double) test) {
      final entries = profile.entries.where((e) => test(e.value)).toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            if (entries.isEmpty)
              Text(l.none)
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in entries)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TypeChip(e.key, dense: true),
                        Text(' ${_fmt(e.value)}'),
                      ],
                    ),
                ],
              ),
          ],
        ),
      );
    }

    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            group(l.weakTo, (m) => m > 1),
            group(l.resists, (m) => m > 0 && m < 1),
            group(l.immuneTo, (m) => m == 0),
          ],
        ),
      ),
    );
  }
}

String _fmt(double m) => switch (m) {
  0 => '0×',
  0.25 => '¼×',
  0.5 => '½×',
  1 => '',
  _ => '${m.toStringAsFixed(0)}×',
};

class _Matrix extends StatelessWidget {
  const _Matrix({required this.chart});

  final TypeChart chart;

  static const _cell = 30.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final types = chart.types;
    Color cellColor(double m) => switch (m) {
      0 => scheme.inverseSurface,
      0.5 => Colors.red.shade300,
      2 => Colors.green.shade400,
      _ => scheme.surfaceContainerHighest,
    };

    Widget header(PokeType t) => Container(
      width: _cell,
      height: _cell,
      margin: const EdgeInsets.all(1),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: typeColor(t.id),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        t.name(context.lang).substring(0, 3),
        style: TextStyle(fontSize: 9, color: onColor(typeColor(t.id))),
      ),
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(width: _cell + 2),
              ...types.map(header),
            ],
          ),
          for (final atk in types)
            Row(
              children: [
                header(atk),
                for (final def in types)
                  Builder(
                    builder: (context) {
                      final m = chart.multiplier(atk.id, def.id);
                      return Tooltip(
                        message:
                            '${atk.name(context.lang)} → ${def.name(context.lang)}: $m×',
                        child: Container(
                          width: _cell,
                          height: _cell,
                          margin: const EdgeInsets.all(1),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: cellColor(m),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _fmt(m),
                            style: TextStyle(
                              fontSize: 11,
                              color: m == 0 ? scheme.onInverseSurface : null,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
