import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../data/models/campaign.dart';
import '../../data/models/dex_entry.dart';
import '../../l10n/gen/app_localizations.dart';

/// "Alle" or the names of the players in [audience].
String audienceLabel(
  AppLocalizations l,
  List<String> audience,
  List<Member> players,
) {
  if (Audience.isEveryone(audience)) return l.audienceAll;
  final names = [
    for (final p in players)
      if (audience.contains(p.uid)) p.displayName,
  ];
  return names.isEmpty ? l.audienceNobody : names.join(', ');
}

/// Lets the DM choose who sees something: everyone, or some players.
/// Returns null when cancelled.
Future<List<String>?> showAudiencePicker(
  BuildContext context, {
  required List<String> current,
  required List<Member> players,
}) => showDialog<List<String>>(
  context: context,
  builder: (context) => _AudienceDialog(current: current, players: players),
);

class _AudienceDialog extends StatefulWidget {
  const _AudienceDialog({required this.current, required this.players});

  final List<String> current;
  final List<Member> players;

  @override
  State<_AudienceDialog> createState() => _AudienceDialogState();
}

class _AudienceDialogState extends State<_AudienceDialog> {
  late var _everyone = Audience.isEveryone(widget.current);
  late final _selected = {
    for (final uid in widget.current)
      if (uid != Audience.everyone) uid,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final valid = _everyone || _selected.isNotEmpty;
    return AlertDialog(
      title: Text(l.audienceTitle),
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      content: SizedBox(
        width: 400,
        child: ListView(
          shrinkWrap: true,
          children: [
            RadioGroup<bool>(
              groupValue: _everyone,
              onChanged: (v) => setState(() => _everyone = v ?? true),
              child: Column(
                children: [
                  RadioListTile(value: true, title: Text(l.audienceAll)),
                  RadioListTile(
                    value: false,
                    title: Text(l.audienceSome),
                    subtitle: Text(l.audienceSomeHint),
                  ),
                ],
              ),
            ),
            if (!_everyone) ...[
              const Divider(),
              if (widget.players.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l.audienceNoPlayers),
                ),
              for (final p in widget.players)
                CheckboxListTile(
                  value: _selected.contains(p.uid),
                  title: Text(p.displayName),
                  onChanged: (on) => setState(
                    () => on! ? _selected.add(p.uid) : _selected.remove(p.uid),
                  ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.pop(
                  context,
                  _everyone ? Audience.all : _selected.toList(),
                )
              : null,
          child: Text(l.confirm),
        ),
      ],
    );
  }
}

/// A chip showing who sees something; tapping it opens the picker.
class AudienceChip extends ConsumerWidget {
  const AudienceChip({
    super.key,
    required this.audience,
    required this.onChanged,
  });

  final List<String> audience;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final players = ref.watch(playersProvider);
    final everyone = Audience.isEveryone(audience);
    return ActionChip(
      avatar: Icon(everyone ? Icons.groups_outlined : Icons.person_outline),
      label: Text(
        '${l.audienceVisibleTo}: ${audienceLabel(l, audience, players)}',
        overflow: TextOverflow.ellipsis,
      ),
      onPressed: () async {
        final result = await showAudiencePicker(
          context,
          current: audience,
          players: players,
        );
        if (result != null) onChanged(result);
      },
    );
  }
}
