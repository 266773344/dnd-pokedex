import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../data/models/species.dart';
import '../../data/models/srd.dart';
import '../../data/repositories/srd_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import 'move_tile.dart';
import 'srd_labels.dart';

/// The 5e values of a species on its dex page, with a form picker.
class StatBlockSection extends ConsumerStatefulWidget {
  const StatBlockSection({super.key, required this.species});

  final Species species;

  @override
  ConsumerState<StatBlockSection> createState() => _StatBlockSectionState();
}

class _StatBlockSectionState extends ConsumerState<StatBlockSection> {
  String? _formId;

  @override
  Widget build(BuildContext context) {
    final srd = ref.watch(srdProvider).value;
    final block = srd?.statBlock(widget.species, _formId);
    if (srd == null || block == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        FormField5e(
          forms: srd.formsOf(widget.species),
          value: block.id,
          onChanged: (id) => setState(() => _formId = id),
        ),
        StatBlockCard(block: block, srd: srd),
        LearnsetCard(block: block, srd: srd),
      ],
    );
  }
}

/// Dropdown for regional and alternate forms; hidden if there's just one.
class FormField5e extends StatelessWidget {
  const FormField5e({
    super.key,
    required this.forms,
    required this.value,
    required this.onChanged,
  });

  final List<StatBlock> forms;
  final String value;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (forms.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: AppLocalizations.of(context).form,
          border: const OutlineInputBorder(),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isDense: true,
            isExpanded: true,
            value: value,
            onChanged: onChanged == null ? null : (id) => onChanged!(id!),
            items: [
              for (final f in forms)
                DropdownMenuItem(
                  value: f.id,
                  child: Text(f.name(context.lang)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatBlockCard extends StatelessWidget {
  const StatBlockCard({super.key, required this.block, required this.srd});

  final StatBlock block;
  final SrdCatalog srd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final text = Theme.of(context).textTheme;
    String feet(Map<String, int> values) => [
      for (final MapEntry(:key, :value) in values.entries)
        '${srdLabel(key, lang)}${value > 0 ? ' ${feetLabel(value, lang)}' : ''}',
    ].join(', ');
    String list(Iterable<String> keys) =>
        keys.map((k) => srdLabel(k, lang)).join(', ');

    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.values5e, style: text.titleMedium),
            const SizedBox(height: 8),
            FactWrap([
              (l.dndAc, '${block.ac}'),
              (l.hpShort, '${block.hp}'),
              (l.hitDice, block.hitDice),
              (l.srShort, block.srLabel),
              (l.minLevel, '${block.minLevel}'),
              (l.size5e, srdLabel(block.size, lang)),
            ]),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final a in StatBlock.attributeKeys)
                  Expanded(
                    child: Column(
                      children: [
                        Text(srdLabel(a, lang), style: text.labelMedium),
                        Text(
                          '${block.attributes[a] ?? '–'}',
                          style: text.titleMedium,
                        ),
                        if (block.attributes[a] case final score?)
                          Text(
                            _signed(StatBlock.modifier(score)),
                            style: text.bodySmall,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            for (final (label, value) in [
              (l.dndSpeed, feet(block.speed)),
              (l.savingThrows, list(block.savingThrows)),
              (l.skills, list(block.skills)),
              (l.senses, feet(block.senses)),
              (
                l.eggGroups,
                block.eggGroups.map((g) => eggGroupLabel(g, lang)).join(', '),
              ),
            ])
              if (value.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '$label: ', style: text.labelLarge),
                        TextSpan(text: value),
                      ],
                    ),
                  ),
                ),
            for (final a in block.abilities)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:
                            '${srd.abilityName(a.id, lang)}'
                            '${a.hidden ? ' (${l.hiddenAbility})' : ''}: ',
                        style: text.labelLarge,
                      ),
                      TextSpan(text: srd.abilities[a.id]?.description ?? ''),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _signed(int n) => n >= 0 ? '+$n' : '$n';
}

/// Moves by level, egg moves and compatible TMs.
class LearnsetCard extends StatelessWidget {
  const LearnsetCard({super.key, required this.block, required this.srd});

  final StatBlock block;
  final SrdCatalog srd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    Widget chips(Iterable<(String moveId, String? prefix)> moves) => Wrap(
      spacing: 6,
      children: [
        for (final (id, prefix) in moves)
          if (srd.move(id) case final move?)
            ActionChip(
              label: Text(
                '${prefix == null ? '' : '$prefix '}${move.name(context.lang)}',
              ),
              onPressed: () => showMoveSheet(context, move),
            ),
      ],
    );

    return Card.outlined(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ExpansionTile(
            shape: const Border(),
            title: Text(l.learnableMoves),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final MapEntry(:key, :value)
                  in block.levelMoves.entries) ...[
                const SizedBox(height: 8),
                Text(
                  key == 1 ? l.startMoves : l.fromLevel(key),
                  style: text.labelLarge,
                ),
                chips([for (final id in value) (id, null)]),
              ],
            ],
          ),
          if (block.tms.isNotEmpty)
            ExpansionTile(
              shape: const Border(),
              title: Text('${l.possibleTms} (${block.tms.length})'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                chips([
                  for (final n in block.tms)
                    if (srd.tm(n) case final tm?) (tm.moveId, tm.label),
                ]),
              ],
            ),
          if (block.eggMoves.isNotEmpty)
            ExpansionTile(
              shape: const Border(),
              title: Text('${l.eggMoves} (${block.eggMoves.length})'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                chips([for (final id in block.eggMoves) (id, null)]),
              ],
            ),
        ],
      ),
    );
  }
}
