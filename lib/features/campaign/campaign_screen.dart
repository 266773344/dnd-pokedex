import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/firebase/firebase_setup.dart';
import '../../core/session.dart';
import '../../data/models/campaign.dart';
import '../../data/repositories/campaign_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../onboarding/welcome_screen.dart';

/// Campaign info, join code and party members. DM gets management actions.
class CampaignScreen extends ConsumerWidget {
  const CampaignScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final campaign = ref.watch(campaignProvider).value;
    final members = ref.watch(membersProvider).value ?? const [];
    final isDm = ref.watch(isDmProvider);
    final myUid = ref.watch(authUidProvider).value;
    final repo = ref.watch(campaignRepositoryProvider);

    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.saveFailed('$e'))));
      }
    }

    if (campaign == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.campaign)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.campaign)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            children: [
              ListTile(
                leading: const Icon(Icons.map_outlined),
                title: Text(campaign.name),
                subtitle: Text(isDm ? l.youAreDm : l.youArePlayer),
                trailing: isDm
                    ? IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: l.rename,
                        onPressed: () async {
                          final name = await _prompt(
                            context,
                            l.campaignName,
                            campaign.name,
                            60,
                          );
                          if (name != null) {
                            await run(() => repo.rename(campaign.id, name));
                          }
                        },
                      )
                    : null,
              ),
              _JoinCodeTile(campaign: campaign, isDm: isDm),
              const Divider(),
              ListTile(
                title: Text(
                  l.partyMembers(members.length),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              for (final m in members)
                ListTile(
                  leading: CircleAvatar(
                    child: Text(m.displayName.characters.first.toUpperCase()),
                  ),
                  title: Text(m.displayName),
                  subtitle: Text(
                    [
                      if (m.uid == campaign.dmUid) l.dmBadge,
                      if (m.uid == myUid) l.you,
                    ].join(' · '),
                  ),
                  trailing: switch ((m.uid == myUid, isDm)) {
                    (true, _) => IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: l.rename,
                      onPressed: () async {
                        final name = await _prompt(
                          context,
                          l.yourName,
                          m.displayName,
                          40,
                        );
                        if (name != null) {
                          await run(
                            () => repo.setDisplayName(campaign.id, name),
                          );
                        }
                      },
                    ),
                    (false, true) => IconButton(
                      icon: const Icon(Icons.person_remove_outlined),
                      tooltip: l.removeMember,
                      onPressed: () async {
                        if (await _confirm(
                          context,
                          l.removeMemberConfirm(m.displayName),
                        )) {
                          await run(
                            () => repo.removeMember(campaign.id, m.uid),
                          );
                        }
                      },
                    ),
                    _ => null,
                  },
                ),
              const Divider(),
              if (isDm)
                ListTile(
                  leading: const Icon(Icons.key),
                  title: Text(l.recoveryCode),
                  subtitle: Text(l.recoveryCodeInfo),
                  onTap: () async {
                    if (!await _confirm(context, l.newRecoveryCodeConfirm)) {
                      return;
                    }
                    await run(() async {
                      final code = await repo.regenerateRecoveryCode(
                        campaign.id,
                      );
                      if (context.mounted) {
                        await showRecoveryCodeDialog(context, code);
                      }
                    });
                  },
                ),
              ListTile(
                leading: Icon(
                  Icons.logout,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(l.leaveCampaign),
                subtitle: isDm ? Text(l.leaveCampaignDmWarning) : null,
                onTap: () async {
                  if (!await _confirm(context, l.leaveCampaignConfirm)) return;
                  await run(() async {
                    // Drop the local campaign first so the membership watcher
                    // doesn't report this as a removal. A DM keeps control
                    // via the recovery code and stays a member.
                    await ref
                        .read(currentCampaignIdProvider.notifier)
                        .set(null);
                    if (!isDm) await repo.leave(campaign.id);
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JoinCodeTile extends ConsumerWidget {
  const _JoinCodeTile({required this.campaign, required this.isDm});

  final Campaign campaign;
  final bool isDm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final code = campaign.joinCode;
    final pretty = '${code.substring(0, 3)} ${code.substring(3)}';
    return ListTile(
      leading: const Icon(Icons.group_add_outlined),
      title: Text(l.joinCode),
      subtitle: Text(
        pretty,
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(letterSpacing: 4, fontFamily: 'monospace'),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.qr_code_2),
            tooltip: l.showJoinQr,
            onPressed: () => showJoinQr(context, campaign),
          ),
          IconButton(
            icon: const Icon(Icons.copy),
            tooltip: l.copy,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(l.copied)));
            },
          ),
          if (isDm)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: l.newJoinCode,
              onPressed: () async {
                if (!await _confirm(context, l.newJoinCodeConfirm)) return;
                try {
                  await ref
                      .read(campaignRepositoryProvider)
                      .rotateJoinCode(campaign);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(l.saveFailed('$e'))));
                  }
                }
              },
            ),
        ],
      ),
    );
  }
}

/// The join code as a QR code that new players scan from the welcome
/// screen.
Future<void> showJoinQr(BuildContext context, Campaign campaign) {
  final l = AppLocalizations.of(context);
  final code = campaign.joinCode;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(campaign.name),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Always dark on white, so it scans in dark mode too.
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(12),
            child: QrImageView(
              data: CampaignRepository.joinLink(code),
              size: 220,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${code.substring(0, 3)} ${code.substring(3)}',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(letterSpacing: 4, fontFamily: 'monospace'),
          ),
          const SizedBox(height: 4),
          Text(l.joinQrHint, textAlign: TextAlign.center),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      ],
    ),
  );
}

Future<String?> _prompt(
  BuildContext context,
  String label,
  String initial,
  int maxLength,
) {
  final controller = TextEditingController(text: initial);
  final l = AppLocalizations.of(context);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: maxLength,
        decoration: InputDecoration(labelText: label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () {
            final v = controller.text.trim();
            Navigator.pop(context, v.isEmpty ? null : v);
          },
          child: Text(l.save),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}

Future<bool> _confirm(BuildContext context, String message) async {
  final l = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.confirm),
            ),
          ],
        ),
      ) ??
      false;
}
