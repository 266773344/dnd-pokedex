import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/audio/sound_effects.dart';
import '../../core/locale.dart';
import '../../core/media_cache.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../core/session.dart';
import '../../core/firebase/firebase_setup.dart';
import '../../data/models/trainer_icon.dart';
import '../../data/repositories/campaign_repository.dart';
import '../../l10n/gen/app_localizations.dart';

/// The developer's Discord profile (opens in the Discord app if installed).
final _discordProfile = Uri.parse(
  'https://discord.com/users/290885717171634186',
);

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);
    final options = <(String?, String)>[
      (null, l.languageSystem),
      ('de', 'Deutsch'),
      ('en', 'English'),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l.navMore)),
      body: ListView(
        children: [
          if (!ref.watch(isDmProvider))
            ListTile(
              leading: Icon(
                (ref
                            .watch(membersProvider)
                            .value
                            ?.where(
                              (m) => m.uid == ref.watch(authUidProvider).value,
                            )
                            .firstOrNull
                            ?.icon ??
                        TrainerIcon.pokeball)
                    .icon,
              ),
              title: Text(l.pickTrainerIcon),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _pickIcon(context, ref),
            ),
          ListTile(
            leading: const Icon(Icons.grid_on),
            title: Text(l.typeChart),
            subtitle: Text(l.typeChartSubtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/settings/types'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.groups_outlined),
            title: Text(l.campaign),
            subtitle: Text(ref.watch(campaignProvider).value?.name ?? ''),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/settings/campaign'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.translate),
            title: Text(l.language),
          ),
          RadioGroup<String?>(
            groupValue: locale?.languageCode,
            onChanged: (code) => ref
                .read(localeProvider.notifier)
                .set(code == null ? null : Locale(code)),
            child: Column(
              children: [
                for (final (code, label) in options)
                  RadioListTile<String?>(value: code, title: Text(label)),
              ],
            ),
          ),
          const Divider(),
          SwitchListTile(
            secondary: const Icon(Icons.volume_up_outlined),
            title: Text(l.soundEffects),
            subtitle: Text(l.soundEffectsSubtitle),
            value: ref.watch(soundEffectsEnabledProvider),
            onChanged: ref.read(soundEffectsEnabledProvider.notifier).set,
          ),
          ListTile(
            leading: const Icon(Icons.music_note_outlined),
            title: Text(l.offlineCries),
            subtitle: Text(l.offlineCriesSize),
            trailing: const Icon(Icons.download_outlined),
            onTap: () => _download(context, ref, images: false),
          ),
          ListTile(
            leading: const Icon(Icons.image_outlined),
            title: Text(l.offlineImages),
            subtitle: Text(l.offlineImagesSize),
            trailing: const Icon(Icons.download_outlined),
            onTap: () => _download(context, ref, images: true),
          ),
          const Divider(),
          AboutListTile(
            icon: const Icon(Icons.info_outline),
            applicationName: l.appTitle,
            aboutBoxChildren: [
              Text(l.aboutText),
              const SizedBox(height: 16),
              Text(l.aboutDiscord),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.discord),
                  label: const Text('Discord'),
                  onPressed: () => launchUrl(
                    _discordProfile,
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ),
            ],
            child: Text(l.about),
          ),
        ],
      ),
    );
  }
}

/// Downloads all cries or all artwork with a progress dialog.
Future<void> _download(
  BuildContext context,
  WidgetRef ref, {
  required bool images,
}) async {
  final catalog = await ref.read(catalogProvider.future);
  final urls = [
    for (final s in catalog.species)
      if (images) ?s.artworkUrl else ...s.allCryUrls,
  ];
  final progress = ValueNotifier<(int, int)>((0, urls.length));
  if (!context.mounted) return;
  final l = AppLocalizations.of(context);
  final dialog = showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(images ? l.offlineImages : l.offlineCries),
      content: ValueListenableBuilder(
        valueListenable: progress,
        builder: (context, p, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(value: p.$2 == 0 ? null : p.$1 / p.$2),
            const SizedBox(height: 12),
            Text(l.offlineProgress(p.$1, p.$2)),
          ],
        ),
      ),
    ),
  );
  await downloadAll(
    urls,
    onProgress: (done, total) {
      progress.value = (done, total);
    },
  );
  if (context.mounted) {
    Navigator.of(context, rootNavigator: true).pop();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.offlineDone)));
  }
  await dialog;
  progress.dispose();
}

Future<void> _pickIcon(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final picked = await showDialog<TrainerIcon>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.pickTrainerIcon),
      content: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final t in TrainerIcon.values)
            IconButton.filledTonal(
              tooltip: t.name,
              onPressed: () => Navigator.pop(context, t),
              icon: Icon(t.icon),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
      ],
    ),
  );
  final cid = ref.read(currentCampaignIdProvider);
  if (picked == null || cid == null) return;
  await ref.read(campaignRepositoryProvider).setIcon(cid, picked);
}
