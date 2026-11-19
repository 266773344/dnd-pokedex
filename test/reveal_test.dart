import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/core/session_watcher.dart';
import 'package:pokedex/data/models/dex_entry.dart';
import 'package:pokedex/features/admin/reveal_panel.dart';
import 'package:pokedex/features/dex/dex_filter.dart';
import 'package:pokedex/features/onboarding/welcome_screen.dart';

import 'helpers.dart';

const _pikachuSeen = DexEntry(key: '25', level: DexLevel.seen);
const _bulbasaurCaught = DexEntry(key: '1', level: DexLevel.caught);

void main() {
  group('visibility', () {
    test('caught reveals everything, seen only unlocked fields', () {
      expect(_bulbasaurCaught.reveals(RevealField.stats), isTrue);
      expect(_pikachuSeen.reveals(RevealField.flavor), isFalse);
      const withFlavor = DexEntry(
        key: '25',
        level: DexLevel.seen,
        fields: {RevealField.flavor},
      );
      expect(withFlavor.reveals(RevealField.flavor), isTrue);
      expect(withFlavor.reveals(RevealField.artwork), isFalse);
    });

    test('the DM sees everything, players only discovered species', () {
      const dm = DexVisibility(entry: null, isDm: true);
      const player = DexVisibility(entry: null, isDm: false);
      expect(dm.listed, isTrue);
      expect(dm.shows(RevealField.stats), isTrue);
      expect(dm.playersSee(RevealField.stats), isFalse);
      expect(player.listed, isFalse);
    });

    test('filterDex respects role and status filter', () async {
      final catalog = await loadCatalog();
      final entries = {'25': _pikachuSeen, '1': _bulbasaurCaught};
      List<String> keys(bool isDm, DexStatusFilter s) => [
        for (final i in filterDex(
          species: catalog.species,
          entries: entries,
          isDm: isDm,
          filter: DexFilter(status: s),
        ))
          i.species.key,
      ];
      expect(keys(false, DexStatusFilter.all), ['1', '25']);
      expect(keys(false, DexStatusFilter.seen), ['25']);
      expect(keys(false, DexStatusFilter.caught), ['1']);
      expect(
        keys(true, DexStatusFilter.all),
        hasLength(catalog.species.length),
      );
      expect(
        keys(true, DexStatusFilter.hidden),
        hasLength(catalog.species.length - 2),
      );
    });
  });

  test('dexDiscoveries reports new and upgraded species only', () {
    final before = {'25': _pikachuSeen};
    final after = {
      '25': const DexEntry(key: '25', level: DexLevel.caught),
      '1': _bulbasaurCaught,
    };
    expect(dexDiscoveries(before, after), [
      ('25', DexLevel.caught),
      ('1', DexLevel.caught),
    ]);
    expect(dexDiscoveries(after, after), isEmpty);
    // Field unlocks or hiding don't notify.
    expect(dexDiscoveries(after, {'25': _pikachuSeen}), isEmpty);
  });

  testWidgets('without a campaign the welcome screen is shown', (tester) async {
    await pumpApp(tester, inCampaign: false);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('players only see discovered Pokémon', (tester) async {
    await pumpApp(tester, isDm: false, entries: {'25': _pikachuSeen});
    expect(find.text('Pikachu'), findsOneWidget);
    expect(find.text('Bisasam'), findsNothing);
    expect(find.text('1 entdeckt · 0 gefangen'), findsOneWidget);

    await tester.tap(find.text('Pikachu'));
    await tester.pumpAndSettle();
    expect(find.byType(RevealPanel), findsNothing);
    // Size is not unlocked for a merely "seen" Pokémon.
    expect(find.text('???'), findsWidgets);
    expect(
      find.text('Über dieses Pokémon ist noch wenig bekannt …'),
      findsOneWidget,
    );
  });

  testWidgets('a removed player is sent back to the welcome screen', (
    tester,
  ) async {
    await pumpApp(tester, isDm: false, isMember: false);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(
      find.text('Du bist nicht mehr Teil dieser Kampagne.'),
      findsOneWidget,
    );
  });

  testWidgets('players with no discoveries get an explanation', (tester) async {
    await pumpApp(tester, isDm: false);
    expect(find.textContaining('Noch keine Pokémon entdeckt'), findsOneWidget);
  });

  testWidgets('the DM sees all Pokémon and the reveal controls', (
    tester,
  ) async {
    await pumpApp(tester, entries: {'25': _pikachuSeen});
    expect(find.text('Bisasam'), findsOneWidget);
    expect(find.text('DM'), findsOneWidget);

    await tester.tap(find.text('Bisasam'));
    await tester.pumpAndSettle();
    expect(find.byType(RevealPanel), findsOneWidget);
    // DM sees real values even though players don't.
    expect(find.text('0,7 m'), findsOneWidget);
  });
}
