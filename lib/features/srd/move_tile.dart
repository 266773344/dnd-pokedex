import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../data/models/srd.dart';
import '../../l10n/gen/app_localizations.dart';
import '../dex/widgets/type_chip.dart';
import 'srd_labels.dart';

/// A move; tapping unfolds its rules. With [level], dice are shown for that
/// level only.
class MoveTile extends StatelessWidget {
  const MoveTile(this.move, {super.key, this.level, this.note, this.trailing});

  final SrdMove move;
  final int? level;

  /// Shown before the summary, e.g. how the move is learned.
  final String? note;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final type = typeColors.containsKey(move.type)
        ? TypeChip(move.type, dense: true)
        : Text(srdLabel(move.type, lang));
    return ExpansionTile(
      shape: const Border(),
      title: Row(
        children: [
          Flexible(child: Text(move.name(lang))),
          const SizedBox(width: 8),
          type,
        ],
      ),
      subtitle: Text(
        [
          ?note,
          if (move.dice case final dice?) dice.format(level),
          '${move.pp} ${l.movePp}',
        ].join(' · '),
      ),
      trailing: trailing,
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      children: [MoveDetails(move, level: level)],
    );
  }
}

class MoveDetails extends StatelessWidget {
  const MoveDetails(this.move, {super.key, this.level});

  final SrdMove move;
  final int? level;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final text = Theme.of(context).textTheme;
    final dice = move.dice;
    final facts = [
      (l.moveTime, srdLabel(move.time, lang)),
      (
        l.moveRange,
        [
          if (move.range != 'distance') srdLabel(move.range, lang),
          if (move.rangeFeet case final feet?) feetLabel(feet, lang),
        ].join(' '),
      ),
      if (move.shape case final shape?)
        (
          l.moveArea,
          '${srdLabel(shape, lang)} ${feetLabel(move.shapeFeet ?? 0, lang)}',
        ),
      (
        l.moveDuration,
        durationLabel(
          move.duration,
          move.durationValue,
          lang,
          concentration: move.concentration,
        ),
      ),
      (l.movePp, '${move.pp}'),
      if (move.power.isNotEmpty)
        (l.movePower, move.power.map((p) => srdLabel(p, lang)).join('/')),
      if (move.attack case final attack?)
        (l.moveAttack, srdLabel(attack, lang)),
      if (move.save case final save?) (l.moveSave, srdLabel(save, lang)),
      if (dice != null)
        (
          switch (dice.type) {
            'healing' => l.moveHealing,
            'reduction' => l.moveReduction,
            _ => l.moveDamage,
          },
          dice.format(level),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FactWrap(facts),
        if (dice != null && level == null && {...dice.tiers}.length > 1)
          Text(l.damageTiers, style: text.bodySmall),
        const SizedBox(height: 8),
        if (lang == 'de') ...[
          if (move.flavorDe case final flavor?) ...[
            Text(flavor),
            const SizedBox(height: 8),
          ],
          Text(l.rulesInEnglish, style: text.labelLarge),
        ],
        Text(move.rulesText(level)),
        if (move.tableRows.isNotEmpty) ...[
          const SizedBox(height: 8),
          Table(
            border: TableBorder.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
            children: [
              for (final (i, row) in [
                move.tableHeaders,
                ...move.tableRows,
              ].indexed)
                TableRow(
                  children: [
                    for (var c = 0; c < move.tableHeaders.length; c++)
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: Text(
                          c < row.length ? row[c] : '',
                          style: i == 0 ? text.labelMedium : text.bodySmall,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ],
        if (move.higherLevels case final higher?) ...[
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${l.higherLevels}: ', style: text.labelLarge),
                TextSpan(text: higher),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Label/value pairs that wrap onto as many lines as needed.
class FactWrap extends StatelessWidget {
  const FactWrap(this.facts, {super.key});

  final List<(String, String)> facts;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        for (final (label, value) in facts)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$label ', style: text.labelMedium),
                TextSpan(text: value, style: text.titleSmall),
              ],
            ),
          ),
      ],
    );
  }
}

/// Shows one move's rules in a sheet.
Future<void> showMoveSheet(BuildContext context, SrdMove move) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              move.name(context.lang),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            MoveDetails(move),
          ],
        ),
      ),
    );
