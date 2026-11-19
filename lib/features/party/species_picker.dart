import 'package:material_ui/material_ui.dart';

import '../../core/locale.dart';
import '../../data/models/species.dart';
import '../../l10n/gen/app_localizations.dart';
import '../dex/widgets/species_artwork.dart';

/// Searchable list of [species] to pick one ([multi] = false) or several.
/// Returns the chosen keys, or null when cancelled.
Future<List<String>?> showSpeciesPicker(
  BuildContext context, {
  required List<Species> species,
  List<String> selected = const [],
  bool multi = false,
  bool Function(Species)? silhouette,
}) => showDialog<List<String>>(
  context: context,
  builder: (context) => _SpeciesPicker(
    species: species,
    selected: selected,
    multi: multi,
    silhouette: silhouette,
  ),
);

class _SpeciesPicker extends StatefulWidget {
  const _SpeciesPicker({
    required this.species,
    required this.selected,
    required this.multi,
    this.silhouette,
  });

  final List<Species> species;
  final List<String> selected;
  final bool multi;
  final bool Function(Species)? silhouette;

  @override
  State<_SpeciesPicker> createState() => _SpeciesPickerState();
}

class _SpeciesPickerState extends State<_SpeciesPicker> {
  var _query = '';
  late final _selected = [...widget.selected];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final shown = [
      for (final s in widget.species)
        if (s.matches(_query)) s,
    ];
    return AlertDialog(
      title: Text(widget.multi ? l.pickSpeciesMulti : l.pickSpecies),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      content: SizedBox(
        width: 420,
        height: 480,
        child: Column(
          children: [
            TextField(
              autofocus: false,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l.searchHint,
              ),
              onChanged: (q) => setState(() => _query = q),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: shown.isEmpty
                  ? Center(child: Text(l.noResults))
                  : ListView.builder(
                      itemCount: shown.length,
                      itemBuilder: (context, i) {
                        final s = shown[i];
                        final on = _selected.contains(s.key);
                        return ListTile(
                          leading: SizedBox.square(
                            dimension: 40,
                            child: SpeciesArtwork(
                              s,
                              size: 40,
                              hero: false,
                              silhouette: widget.silhouette?.call(s) ?? false,
                            ),
                          ),
                          title: Text(s.name(lang)),
                          subtitle: Text(s.displayNumber),
                          trailing: widget.multi
                              ? Checkbox(
                                  value: on,
                                  onChanged: (_) => _toggle(s.key),
                                )
                              : null,
                          selected: on,
                          onTap: () => widget.multi
                              ? _toggle(s.key)
                              : Navigator.pop(context, [s.key]),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        if (widget.multi)
          FilledButton(
            onPressed: () => Navigator.pop(context, _selected),
            child: Text(l.confirm),
          ),
      ],
    );
  }

  void _toggle(String key) => setState(
    () => _selected.contains(key) ? _selected.remove(key) : _selected.add(key),
  );
}
