import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  testWidgets('phone: bottom navigation, detail opens as a page', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(360, 780));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await tester.tap(find.text('Bisasam'));
    await tester.pumpAndSettle();
    expect(find.text('Samen-Pokémon'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('small tablet: navigation rail', (tester) async {
    await pumpApp(tester, size: const Size(700, 1000));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('large tablet: list and detail side by side', (tester) async {
    await pumpApp(tester, size: const Size(1200, 800));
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
    await pumpApp(tester);
    await tester.enterText(find.byType(SearchBar), 'glumanda');
    await tester.pumpAndSettle();
    expect(find.text('Glumanda'), findsOneWidget);
    expect(find.text('Bisasam'), findsNothing);
  });
}
