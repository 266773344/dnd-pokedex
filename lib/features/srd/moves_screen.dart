import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../data/models/srd.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/repositories/srd_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../dex/widgets/type_chip.dart';
import 'move_tile.dart';
import 'srd_labels.dart';

/// Lets the user choose a move for a Pokémon; null when they go back.
Future<SrdMove?> pickMove(
  BuildContext context, {
  required StatBlock? learner,
  required int level,
  required Set<String> known,
}) => Navigator.of(context, rootNavigator: true).push<SrdMove>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (context) => MovesScreen(
      learner: learner,
      level: level,
      known: known,
      onPick: (move) => Navigator.pop(context, move),
    ),
  ),
);

enum MoveSource { level, tm, egg, all }

/// One row: a move plus how it's obtained.
typedef MoveRow = ({SrdMove move, String? note});

/// The moves offered for [source], in learning order.
List<MoveRow> movesFor(
  SrdCatalog srd,
  MoveSource source,
  StatBlock? learner,
  AppLocalizations l,
  String lang,
) {
  MoveRow? row(String id, String? note) => switch (srd.move(id)) {
    final move? => (move: move, note: note),
    null => null,
  };
  MoveRow? tmRow(SrdTm tm) => row(
    tm.moveId,
    [tm.label, if (tm.cost case final c?) pokedollars(c, lang)].join(' · '),
  );
  return switch (source) {
    MoveSource.level => [
      for (final MapEntry(:key, :value) in {...?learner?.levelMoves}.entries)
        for (final id in value)
          ?row(id, key == 1 ? l.startMoves : l.fromLevel(key)),
    ],
    MoveSource.egg => [
      for (final id in learner?.eggMoves ?? const <String>[]) ?row(id, null),
    ],
    // Without a learner: every TM.
    MoveSource.tm =>
      learner == null
          ? [for (final tm in srd.tms) ?tmRow(tm)]
          : [
              for (final n in learner.tms)
                if (srd.tm(n) case final tm?) ?tmRow(tm),
            ],
    MoveSource.all => [for (final m in srd.moves) (move: m, note: null)],
  };
}

/// All moves (or TMs) with search and type filter; with [onPick] it's a
/// picker that starts with what [learner] can learn.
class MovesScreen extends ConsumerStatefulWidget {
  const MovesScreen({
    super.key,
    this.tmsOnly = false,
    this.learner,
    this.level,
    this.known = const {},
    this.onPick,
  });

  final bool tmsOnly;
  final StatBlock? learner;
  final int? level;
  final Set<String> known;
  final ValueChanged<SrdMove>? onPick;

  @override
  ConsumerState<MovesScreen> createState() => _MovesScreenState();
}

class _MovesScreenState extends ConsumerState<MovesScreen> {
  var _query = '';
  String? _type;
  late var _source = widget.tmsOnly
      ? MoveSource.tm
      : widget.learner == null
      ? MoveSource.all
      : MoveSource.level;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final srd = ref.watch(srdProvider);
    final types = ref.watch(catalogProvider).value?.typeChart.types ?? [];
    final rows = [
      if (srd.value case final s?)
        for (final r in movesFor(s, _source, widget.learner, l, lang))
          if ((_type == null || r.move.type == _type) &&
              // "TM 013" and "13" find TMs, too.
              (r.move.matches(_query) ||
                  (r.note?.toLowerCase().contains(
                        _query.trim().toLowerCase(),
                      ) ??
                      false)))
            r,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.onPick != null
              ? l.addMove
              : widget.tmsOnly
              ? l.tms
              : l.moves,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SearchBar(
              hintText: l.searchMoves,
              leading: const Icon(Icons.search),
              elevation: const WidgetStatePropertyAll(0),
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          if (widget.learner != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: SegmentedButton<MoveSource>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: MoveSource.level,
                    label: Text(l.sourceLearnable),
                  ),
                  ButtonSegment(value: MoveSource.tm, label: Text(l.sourceTm)),
                  ButtonSegment(
                    value: MoveSource.egg,
                    label: Text(l.sourceEgg),
                  ),
                  ButtonSegment(
                    value: MoveSource.all,
                    label: Text(l.sourceAll),
                  ),
                ],
                selected: {_source},
                onSelectionChanged: (s) => setState(() => _source = s.first),
              ),
            ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final t in [null, ...types])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(t?.name(lang) ?? l.allTypes),
                      selected: _type == t?.id,
                      selectedColor: t == null ? null : typeColor(t.id),
                      labelStyle: t != null && _type == t.id
                          ? TextStyle(color: onColor(typeColor(t.id)))
                          : null,
                      onSelected: (_) => setState(() => _type = t?.id),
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
              _ when rows.isEmpty => Center(child: Text(l.nothingFound)),
              _ => ListView.builder(
                itemCount: rows.length,
                itemBuilder: (context, i) {
                  final (:move, :note) = rows[i];
                  return MoveTile(
                    move,
                    key: ValueKey('${_source.name}-$note-${move.id}'),
                    level: widget.level,
                    note: note,
                    trailing: switch (widget.onPick) {
                      null => null,
                      _ when widget.known.contains(move.id) => const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(Icons.check),
                      ),
                      final onPick => IconButton.filledTonal(
                        tooltip: l.add,
                        onPressed: () => onPick(move),
                        icon: const Icon(Icons.add),
                      ),
                    },
                  );
                },
              ),
            },
          ),
        ],
      ),
    );
  }
}
