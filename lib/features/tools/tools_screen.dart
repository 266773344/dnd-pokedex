import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
        ],
      ),
    );
  }
}
