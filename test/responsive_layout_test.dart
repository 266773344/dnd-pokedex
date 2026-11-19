import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app.dart';
import 'package:flutter/services.dart';
import 'package:pokedex/core/locale.dart';
import 'package:pokedex/data/repositories/catalog_repository.dart';
import 'package:pokedex/features/dex/widgets/species_artwork.dart';
import 'package:shared_preferences/shared_preferences.dart';

late Catalog _catalog;

Future<void> _pumpApp(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'locale': 'de'});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        networkImagesEnabledProvider.overrideWithValue(false),
        catalogProvider.overrideWith((ref) => _catalog),
      ],
      child: const PokedexApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    _catalog = await Catalog.load(rootBundle);
  });

  testWidgets('phone: bottom navigation, detail opens as a page', (
    tester,
  ) async {
    await _pumpApp(tester, const Size(360, 780));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await tester.tap(find.text('Bisasam'));
    await tester.pumpAndSettle();
    expect(find.text('Samen-Pokémon'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('small tablet: navigation rail, detail as a page', (
    tester,
  ) async {
    await _pumpApp(tester, const Size(700, 1000));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('large tablet: list and detail side by side', (tester) async {
    await _pumpApp(tester, const Size(1200, 800));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Wähle ein Pokémon aus'), findsOneWidget);

    await tester.tap(find.text('Bisasam'));
    await tester.pumpAndSettle();
    // Grid stays visible next to the detail pane.
    expect(find.text('Bisaknosp'), findsOneWidget);
    expect(find.text('Samen-Pokémon'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('search filters the grid', (tester) async {
    await _pumpApp(tester, const Size(360, 780));
    await tester.enterText(find.byType(SearchBar), 'glumanda');
    await tester.pumpAndSettle();
    expect(find.text('Glumanda'), findsOneWidget);
    expect(find.text('Bisasam'), findsNothing);
  });
}
