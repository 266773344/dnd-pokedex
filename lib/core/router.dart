import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/admin/custom_species_editor.dart';
import '../features/campaign/campaign_screen.dart';
import '../features/dex/dex_detail_screen.dart';
import '../features/dex/dex_screen.dart';
import '../features/party/log_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/party/bag_screen.dart';
import '../features/party/party_pokemon_screen.dart';
import '../features/party/team_screen.dart';
import '../features/regions/regions_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/srd/items_screen.dart';
import '../features/srd/moves_screen.dart';
import '../features/map/map_screen.dart';
import '../features/tools/type_chart_screen.dart';
import 'responsive/breakpoints.dart';
import 'session.dart';
import 'session_watcher.dart';
import 'shell/adaptive_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects whenever the device joins or leaves a campaign.
  final campaignId = ValueNotifier(ref.read(currentCampaignIdProvider));
  ref.listen(currentCampaignIdProvider, (_, id) => campaignId.value = id);
  ref.onDispose(campaignId.dispose);

  final router = GoRouter(
    initialLocation: '/dex',
    refreshListenable: campaignId,
    redirect: (context, state) {
      final atWelcome = state.matchedLocation == '/welcome';
      if (campaignId.value == null) return atWelcome ? null : '/welcome';
      return atWelcome ? '/dex' : null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) =>
            SessionWatcher(child: AdaptiveShell(navigationShell: shell)),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dex',
                builder: (context, state) => const DexScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const CustomSpeciesEditor(),
                  ),
                  GoRoute(
                    path: 'edit/:key',
                    builder: (context, state) => CustomSpeciesEditor(
                      speciesKey: state.pathParameters['key'],
                    ),
                  ),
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
                path: '/team',
                builder: (context, state) => const TeamScreen(),
                routes: [
                  GoRoute(
                    path: 'bag/:uid',
                    builder: (context, state) =>
                        BagScreen(uid: state.pathParameters['uid']!),
                  ),
                  GoRoute(
                    path: 'pokemon/:id',
                    builder: (context, state) =>
                        PartyPokemonScreen(id: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (context, state) => const MapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/log',
                builder: (context, state) => const LogScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: 'campaign',
                    builder: (context, state) => const CampaignScreen(),
                  ),
                  GoRoute(
                    path: 'types',
                    builder: (context, state) => const TypeChartScreen(),
                  ),
                  GoRoute(
                    path: 'items',
                    builder: (context, state) => const ItemsScreen(),
                  ),
                  GoRoute(
                    path: 'moves',
                    builder: (context, state) => const MovesScreen(),
                  ),
                  GoRoute(
                    path: 'tms',
                    builder: (context, state) =>
                        const MovesScreen(tmsOnly: true),
                  ),
                  GoRoute(
                    path: 'regions',
                    builder: (context, state) => const RegionsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
