import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/dex/dex_detail_screen.dart';
import '../features/dex/dex_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/tools/tools_screen.dart';
import '../features/tools/type_chart_screen.dart';
import 'responsive/breakpoints.dart';
import 'shell/adaptive_shell.dart';

final routerProvider = Provider<GoRouter>(
  (ref) => GoRouter(
    initialLocation: '/dex',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            AdaptiveShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dex',
                builder: (context, state) => const DexScreen(),
                routes: [
                  GoRoute(
                    path: ':key',
                    // On wide screens the detail is shown beside the list, so
                    // the route swaps the whole list-detail page in place.
                    pageBuilder: (context, state) {
                      final key = state.pathParameters['key']!;
                      if (WindowSize.of(context).isExpanded) {
                        return NoTransitionPage(
                          key: const ValueKey('dex-list-detail'),
                          child: DexScreen(selectedKey: key),
                        );
                      }
                      return MaterialPage(
                        key: state.pageKey,
                        child: DexDetailScreen(speciesKey: key),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tools',
                builder: (context, state) => const ToolsScreen(),
                routes: [
                  GoRoute(
                    path: 'types',
                    builder: (context, state) => const TypeChartScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  ),
);
