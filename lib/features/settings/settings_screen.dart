import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:go_router/go_router.dart';

import '../../core/locale.dart';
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
