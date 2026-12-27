import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/cry_player.dart';
import '../../core/locale.dart';
import '../../core/session.dart';
import '../../data/models/cry_spec.dart';
import '../../data/models/localized.dart';
import '../../data/models/species.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/repositories/custom_species_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../dex/widgets/species_artwork.dart';
import '../dex/widgets/type_chip.dart';
import '../regions/region_field.dart';

/// Limit for the regular and shiny picture together: Firestore documents are
/// limited to 1 MiB and base64 adds a third.
const maxImageBytes = 700 * 1024;

const _statKeys = [
  'hp',
  'attack',
  'defense',
  'special-attack',
  'special-defense',
  'speed',
];

/// DM-only screen to create or edit a custom Pokémon. [speciesKey] is null
/// for a new one.
class CustomSpeciesEditor extends ConsumerStatefulWidget {
  const CustomSpeciesEditor({super.key, this.speciesKey});

  final String? speciesKey;

  @override
  ConsumerState<CustomSpeciesEditor> createState() =>
      _CustomSpeciesEditorState();
}

class _CustomSpeciesEditorState extends ConsumerState<CustomSpeciesEditor> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _genus = TextEditingController();
  final _flavor = TextEditingController();
  final _number = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _abilities = TextEditingController();
  final _stats = {for (final k in _statKeys) k: TextEditingController()};

  Species? _original;

  /// The form's content when it was opened, to detect unsaved changes.
  String? _initial;
  var _loaded = false;
  var _types = <String>[];
  var _genderRate = 4;
  var _genderless = false;
  var _legendary = false;
  Uint8List? _image;
  Uint8List? _shinyImage;
  String? _region;
  CrySpec? _cry;
  var _saving = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _genus,
      _flavor,
      _number,
      _height,
      _weight,
      _abilities,
      ..._stats.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Fills the form once, from the existing species or with defaults.
  void _load(Species? s, List<Species> custom, String lang) {
    if (_loaded) return;
    _loaded = true;
    final num = NumberFormat.decimalPattern(lang);
    if (s == null) {
      final next = custom.fold(0, (m, c) => c.number > m ? c.number : m) + 1;
      _number.text = '$next';
      _cry = CrySpec.random();
      return;
    }
    _original = s;
    _name.text = s.names.resolve(lang) ?? '';
    _genus.text = s.genus.resolve(lang) ?? '';
    _flavor.text = s.flavor.resolve(lang) ?? '';
    _number.text = '${s.number}';
    _height.text = s.heightDm == 0 ? '' : num.format(s.heightM);
    _weight.text = s.weightHg == 0 ? '' : num.format(s.weightKg);
    _abilities.text = s.abilities.map((a) => a.id).join(', ');
    for (final k in _statKeys) {
      if (s.stats[k] case final v?) _stats[k]!.text = '$v';
    }
    _types = [...s.types];
    _genderless = s.genderless;
    _genderRate = s.genderless ? 4 : s.genderRate;
    _legendary = s.legendary;
    _image = s.imageBytes;
    _shinyImage = s.shinyBytes;
    _region = s.customRegion;
    _cry = s.crySpec;
  }

  double? _parseDecimal(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  LocalizedText _localized(LocalizedText? old, String value, String lang) =>
      LocalizedText(
        {...?old?.values, lang: value.trim()}..removeWhere((_, v) => v.isEmpty),
      );

  Species _build(String lang) {
    final o = _original;
    return Species(
      key: o?.key ?? Species.customPrefix,
      number: int.tryParse(_number.text.trim()) ?? 0,
      names: _localized(o?.names, _name.text, lang),
      genus: _localized(o?.genus, _genus.text, lang),
      flavor: _localized(o?.flavor, _flavor.text, lang),
      types: _types,
      heightDm: ((_parseDecimal(_height.text) ?? 0) * 10).round(),
      weightHg: ((_parseDecimal(_weight.text) ?? 0) * 10).round(),
      genderRate: _genderless ? -1 : _genderRate,
      legendary: _legendary,
      abilities: [
        for (final a in _abilities.text.split(','))
          if (a.trim().isNotEmpty) SpeciesAbility(id: a.trim(), hidden: false),
      ],
      stats: {
        for (final MapEntry(:key, :value) in _stats.entries)
          key: ?int.tryParse(value.text.trim()),
      },
      isCustom: true,
      imageBytes: _image,
      shinyBytes: _shinyImage,
      customRegion: _region,
      crySpec: _cry,
    );
  }

  String _snapshot(Species s) => jsonEncode(s.toCustomJson());

  Future<bool> _confirmDiscard() async {
    final l = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(l.discardChanges),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l.keepEditing),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l.discard),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pickImage({bool shiny = false}) async {
    final l = AppLocalizations.of(context);
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final other = shiny ? _image : _shinyImage;
    if (bytes.length + (other?.length ?? 0) > maxImageBytes) {
      _snack(l.imageTooLarge);
      return;
    }
    setState(() => shiny ? _shinyImage = bytes : _image = bytes);
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    if (_types.isEmpty) {
      _snack(l.pickAType);
      return;
    }
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null) return;
    setState(() => _saving = true);
    try {
      final key = await ref
          .read(customSpeciesRepositoryProvider)
          .save(cid, _build(context.lang));
      if (mounted) context.go('/dex/$key');
    } catch (e) {
      if (mounted) _snack(l.saveFailed('$e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final id = _original?.customId;
    final cid = ref.read(currentCampaignIdProvider);
    if (id == null || cid == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l.deleteCustomConfirm(_name.text)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(customSpeciesRepositoryProvider).delete(cid, id);
      if (mounted) context.go('/dex');
    } catch (e) {
      if (mounted) _snack(l.saveFailed('$e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = context.lang;
    final key = widget.speciesKey;
    final catalog = ref.watch(dexCatalogProvider).value;
    final existing = key == null ? null : catalog?.byKey(key);
    if (catalog == null || (key != null && existing == null && !_loaded)) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    _load(existing, ref.read(customSpeciesProvider), lang);
    final types = ref.watch(catalogProvider).value?.typeChart.types ?? [];
    final preview = _build(lang);
    _initial ??= _snapshot(preview);

    String? required(String? v) =>
        (v == null || v.trim().isEmpty) ? l.required : null;
    String? optionalDecimal(String? v) =>
        (v == null || v.trim().isEmpty || _parseDecimal(v) != null)
        ? null
        : l.invalidNumber;
    String? optionalInt(String? v) =>
        (v == null || v.trim().isEmpty || int.tryParse(v.trim()) != null)
        ? null
        : l.invalidNumber;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (_snapshot(_build(lang)) == _initial || await _confirmDiscard()) {
          navigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(key == null ? l.newCustomSpecies : l.editCustomSpecies),
          actions: [
            if (_original != null)
              IconButton(
                tooltip: l.delete,
                onPressed: _saving ? null : _delete,
                icon: const Icon(Icons.delete_outline),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(l.save),
              ),
            ),
          ],
        ),
        body: Form(
          key: _form,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Center(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _pickImage,
                      child: Ink(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: SpeciesArtwork(preview, size: 180),
                            ),
                            const Positioned(
                              right: 8,
                              bottom: 8,
                              child: Icon(Icons.add_photo_alternate_outlined),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.imageHint,
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  if (_image != null)
                    Center(
                      child: TextButton(
                        onPressed: () => setState(() => _image = null),
                        child: Text(l.removeImage),
                      ),
                    ),
                  const SizedBox(height: 8),
                  _ShinyImageField(
                    bytes: _shinyImage,
                    onPick: () => _pickImage(shiny: true),
                    onRemove: () => setState(() => _shinyImage = null),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 96,
                        child: TextFormField(
                          controller: _number,
                          decoration: InputDecoration(
                            labelText: l.number,
                            prefixText: 'C',
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: (v) => required(v) ?? optionalInt(v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _name,
                          decoration: InputDecoration(labelText: l.yourName),
                          textCapitalization: TextCapitalization.words,
                          maxLength: 40,
                          validator: required,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  TextFormField(
                    controller: _genus,
                    decoration: InputDecoration(
                      labelText: l.genus,
                      hintText: l.genusHint,
                    ),
                    maxLength: 40,
                  ),
                  TextFormField(
                    controller: _flavor,
                    decoration: InputDecoration(labelText: l.fieldFlavor),
                    minLines: 2,
                    maxLines: 6,
                    maxLength: 500,
                  ),
                  RegionField(
                    value: _region,
                    onChanged: (id) => setState(() => _region = id),
                  ),
                  const SizedBox(height: 16),
                  Text(l.types, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final t in types)
                        FilterChip(
                          label: Text(t.name(lang)),
                          selected: _types.contains(t.id),
                          selectedColor: typeColor(t.id),
                          labelStyle: _types.contains(t.id)
                              ? TextStyle(color: onColor(typeColor(t.id)))
                              : null,
                          showCheckmark: false,
                          onSelected: (on) => setState(() {
                            if (!on) {
                              _types.remove(t.id);
                            } else if (_types.length < 2) {
                              _types.add(t.id);
                            } else {
                              _types = [_types.first, t.id];
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _height,
                          decoration: InputDecoration(
                            labelText: l.height,
                            suffixText: 'm',
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: optionalDecimal,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _weight,
                          decoration: InputDecoration(
                            labelText: l.weight,
                            suffixText: 'kg',
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: optionalDecimal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.genderless),
                    value: _genderless,
                    onChanged: (v) => setState(() => _genderless = v),
                  ),
                  if (!_genderless) ...[
                    Text(
                      l
                          .genderRatio(
                            ((8 - _genderRate) * 12.5).toStringAsFixed(1),
                            (_genderRate * 12.5).toStringAsFixed(1),
                          )
                          .replaceAll('\n', '  ·  '),
                      textAlign: TextAlign.center,
                    ),
                    Slider(
                      value: _genderRate.toDouble(),
                      max: 8,
                      divisions: 8,
                      onChanged: (v) => setState(() => _genderRate = v.round()),
                    ),
                  ],
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.legendary),
                    value: _legendary,
                    onChanged: (v) => setState(() => _legendary = v),
                  ),
                  TextFormField(
                    controller: _abilities,
                    decoration: InputDecoration(
                      labelText: l.abilities,
                      hintText: l.abilitiesHint,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l.baseStats,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      for (final k in _statKeys)
                        SizedBox(
                          width: 100,
                          child: TextFormField(
                            controller: _stats[k],
                            decoration: InputDecoration(
                              labelText: statLabel(l, k),
                            ),
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _CryEditor(
                    spec: _cry,
                    onChanged: (spec) => setState(() => _cry = spec),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Optional picture of the shiny variant.
class _ShinyImageField extends StatelessWidget {
  const _ShinyImageField({
    required this.bytes,
    required this.onPick,
    required this.onRemove,
  });

  final Uint8List? bytes;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: SizedBox.square(
        dimension: 48,
        child: bytes == null
            ? const Icon(Icons.auto_awesome_outlined)
            : Image.memory(
                bytes!,
                errorBuilder: (_, _, _) => const Icon(Icons.auto_awesome),
              ),
      ),
      title: Text(bytes == null ? l.shinyImageAdd : l.shinyImage),
      trailing: bytes == null
          ? const Icon(Icons.add_photo_alternate_outlined)
          : IconButton(
              tooltip: l.shinyImageRemove,
              onPressed: onRemove,
              icon: const Icon(Icons.close),
            ),
      onTap: onPick,
    );
  }
}

String statLabel(AppLocalizations l, String key) => switch (key) {
  'hp' => l.statHp,
  'attack' => l.statAttack,
  'defense' => l.statDefense,
  'special-attack' => l.statSpAttack,
  'special-defense' => l.statSpDefense,
  'speed' => l.statSpeed,
  _ => key,
};

/// Roll a generated cry, preview it, or go without one.
class _CryEditor extends ConsumerWidget {
  const _CryEditor({required this.spec, required this.onChanged});

  final CrySpec? spec;
  final ValueChanged<CrySpec?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final catalog = ref.watch(catalogProvider).value;
    final s = spec;
    String base(int n) => catalog?.byKey('$n')?.name(context.lang) ?? '#$n';

    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.fieldCry, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              s == null
                  ? l.noCry
                  : l.cryRecipe(
                      s.bases.map(base).join(' + '),
                      s.pitch.toStringAsFixed(2),
                      s.speed.toStringAsFixed(2),
                    ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () {
                    final next = CrySpec.random();
                    onChanged(next);
                    ref
                        .read(cryPlayerProvider)
                        .play(CrySource.fromSpec(next))
                        .catchError((Object _) {});
                  },
                  icon: const Icon(Icons.casino_outlined),
                  label: Text(l.rollCry),
                ),
                if (s != null) ...[
                  OutlinedButton.icon(
                    onPressed: () => ref
                        .read(cryPlayerProvider)
                        .play(CrySource.fromSpec(s))
                        .catchError((Object _) {}),
                    icon: const Icon(Icons.volume_up),
                    label: Text(l.playCry),
                  ),
                  TextButton(
                    onPressed: () => onChanged(null),
                    child: Text(l.removeCry),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
