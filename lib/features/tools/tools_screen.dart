import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../l10n/gen/app_localizations.dart';

class ToolsScreen extends ConsumerWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.navTools)),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.grid_on),
            title: Text(l.typeChart),
            subtitle: Text(l.typeChartSubtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/tools/types'),
          ),
          ListTile(
            leading: const Icon(Icons.backpack_outlined),
            title: Text(l.items),
            subtitle: Text(l.itemsSubtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/tools/items'),
          ),
          ListTile(
            leading: const Icon(Icons.flash_on_outlined),
            title: Text(l.moves),
            subtitle: Text(l.movesSubtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/tools/moves'),
          ),
          ListTile(
            leading: const Icon(Icons.album_outlined),
            title: Text(l.tms),
            subtitle: Text(l.tmsSubtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/tools/tms'),
          ),
          if (ref.watch(isDmProvider))
            ListTile(
              leading: const Icon(Icons.map_outlined),
              title: Text(l.regions),
              subtitle: Text(l.regionsSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/tools/regions'),
            ),
        ],
      ),
    );
  }
}
