import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:go_router/go_router.dart';

import '../../core/locale.dart';
import '../../core/media_cache.dart';
import '../../data/models/species.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../core/session.dart';
import '../../l10n/gen/app_localizations.dart';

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
      appBar: AppBar(title: Text(l.navSettings)),
      body: ListView(
        children: [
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
          ListTile(
            leading: const Icon(Icons.music_note_outlined),
            title: Text(l.offlineCries),
            subtitle: Text(l.offlineCriesSize),
            trailing: const Icon(Icons.download_outlined),
            onTap: () => _download(
              context,
              ref,
              title: l.offlineCries,
              urls: (s) => s.allCryUrls,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.image_outlined),
            title: Text(l.offlineImages),
            subtitle: Text(l.offlineImagesSize),
            trailing: const Icon(Icons.download_outlined),
            onTap: () => _download(
              context,
              ref,
              title: l.offlineImages,
              urls: (s) => [?s.artworkUrl],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.auto_awesome_outlined),
            title: Text(l.offlineShinies),
            subtitle: Text(l.offlineImagesSize),
            trailing: const Icon(Icons.download_outlined),
            onTap: () => _download(
              context,
              ref,
              title: l.offlineShinies,
              urls: (s) => [?s.shinyArtworkUrl],
            ),
          ),
          const Divider(),
          AboutListTile(
            icon: const Icon(Icons.info_outline),
            applicationName: l.appTitle,
            aboutBoxChildren: [Text(l.aboutText)],
            child: Text(l.about),
          ),
        ],
      ),
    );
  }
}

/// Downloads some media of every species with a progress dialog.
Future<void> _download(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required List<String> Function(Species) urls,
}) async {
  final catalog = await ref.read(catalogProvider.future);
  final all = [for (final s in catalog.species) ...urls(s)];
  final progress = ValueNotifier<(int, int)>((0, all.length));
  if (!context.mounted) return;
  final l = AppLocalizations.of(context);
  final dialog = showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(title),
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
    all,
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
