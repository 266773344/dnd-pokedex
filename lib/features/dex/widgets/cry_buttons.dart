import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/cry_player.dart';
import '../../../core/session.dart';
import '../../../data/models/dex_entry.dart';
import '../../../data/models/species.dart';
import '../../../data/repositories/dex_repository.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../admin/audience_picker.dart';

/// Play button for a species' cry, a modern/retro toggle where both exist,
/// and for the DM a "play for the party" broadcast button.
class CryButtons extends ConsumerStatefulWidget {
  const CryButtons({super.key, required this.species, required this.vis});

  final Species species;
  final DexVisibility vis;

  @override
  ConsumerState<CryButtons> createState() => _CryButtonsState();
}

class _CryButtonsState extends ConsumerState<CryButtons> {
  var _legacy = false;

  void _snack(String text) =>
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(text)));

  Future<void> _play(CrySource source) async {
    try {
      await ref.read(cryPlayerProvider).play(source);
    } catch (_) {
      if (mounted) _snack(AppLocalizations.of(context).cryFailed);
    }
  }

  Future<void> _broadcast(CrySource source, List<String> audience) async {
    final l = AppLocalizations.of(context);
    final cid = ref.read(currentCampaignIdProvider);
    if (cid == null) return;
    try {
      await ref
          .read(dexRepositoryProvider)
          .broadcastCry(cid, source, audience: audience);
      if (mounted) _snack(l.broadcastSent);
    } catch (e) {
      if (mounted) _snack(l.saveFailed('$e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final species = widget.species;
    final vis = widget.vis;
    final source = CrySource.of(species, legacy: _legacy);
    if (CrySource.of(species) == null) return const SizedBox.shrink();

    final unlocked = vis.shows(RevealField.cry);
    final hiddenForPlayers = vis.isDm && !vis.playersSee(RevealField.cry);

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Badge(
          isLabelVisible: hiddenForPlayers,
          label: const Icon(Icons.visibility_off, size: 10),
          child: IconButton.filledTonal(
            tooltip: unlocked ? l.playCry : l.cryLocked,
            onPressed: unlocked && source != null ? () => _play(source) : null,
            icon: Icon(unlocked ? Icons.volume_up : Icons.lock_outline),
          ),
        ),
        if (unlocked && species.legacyCry)
          SegmentedButton<bool>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              ButtonSegment(value: false, label: Text(l.cryModern)),
              ButtonSegment(value: true, label: Text(l.cryRetro)),
            ],
            selected: {_legacy},
            onSelectionChanged: (s) => setState(() => _legacy = s.first),
          ),
        if (vis.isDm && source != null)
          PopupMenuButton<bool>(
            tooltip: l.broadcastCry,
            icon: const Icon(Icons.campaign_outlined),
            style: IconButton.styleFrom(
              side: BorderSide(color: Theme.of(context).colorScheme.outline),
            ),
            onSelected: (some) async {
              var audience = Audience.all;
              if (some) {
                final picked = await showAudiencePicker(
                  context,
                  current: const [],
                  players: ref.read(playersProvider),
                );
                if (picked == null) return;
                audience = picked;
              }
              await _broadcast(source, audience);
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: false, child: Text(l.broadcastToAll)),
              PopupMenuItem(value: true, child: Text(l.broadcastToSome)),
            ],
          ),
      ],
    );
  }
}
