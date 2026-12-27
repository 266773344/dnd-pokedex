import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/data/models/species.dart';
import 'package:pokedex/data/models/srd.dart';
import 'package:pokedex/data/repositories/catalog_repository.dart';
import 'package:pokedex/data/repositories/srd_repository.dart';
import 'package:pokedex/features/dex/widgets/type_chip.dart';
import 'package:pokedex/features/srd/srd_labels.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SrdCatalog srd;
  late Catalog catalog;

  setUpAll(() async {
    srd = await loadSrd();
    catalog = await loadCatalog();
  });

  group('bundled data', () {
    test('every species has 5e values, moves and known abilities', () {
      for (final s in catalog.species) {
        final forms = srd.formsOf(s);
        expect(forms, isNotEmpty, reason: s.name('de'));
        for (final f in forms) {
          expect(f.levelMoves[1], isNotEmpty, reason: f.id);
          for (final m in [
            ...f.levelMoves.values.expand((m) => m),
            ...f.eggMoves,
          ]) {
            expect(srd.move(m), isNotNull, reason: '${f.id}: $m');
          }
          for (final n in f.tms) {
            expect(srd.tm(n), isNotNull, reason: '${f.id}: TM $n');
          }
          for (final a in f.abilities) {
            expect(srd.abilities[a.id], isNotNull, reason: '${f.id}: ${a.id}');
          }
        }
      }
    });

    test('all items have a German description', () {
      expect(srd.items.length, 306 + 256);
      for (final i in srd.items) {
        expect(i.texts.values['de'], isNotEmpty, reason: i.id);
        expect(i.texts.values['de'], isNot(i.texts.values['en']), reason: i.id);
      }
      expect(srd.item('tm-13')!.name('de'), 'TM 013 – Eisstrahl');
    });

    test('moves have official German names and descriptions', () {
      expect(srd.move('swords-dance')!.name('de'), 'Schwerttanz');
      expect(srd.move('draco-power')!.name('de'), 'Drachenmacht');
      for (final m in srd.moves) {
        // Not from the games.
        if (const {'draco-power', 'halo-song'}.contains(m.id)) continue;
        expect(m.flavorDe, isNotEmpty, reason: m.id);
        expect(m.flavorDe, isNot(contains('vergessen lassen')), reason: m.id);
        expect(m.flavorDe, isNot(contains('\u00ad')), reason: m.id);
      }
    });

    test('every TM teaches a known move', () {
      expect(srd.tms, hasLength(256));
      for (final t in srd.tms) {
        expect(srd.move(t.moveId), isNotNull, reason: t.label);
      }
    });

    test('rules texts have no placeholders left', () {
      for (final m in srd.moves) {
        expect(m.rulesText(), isNot(contains('{')), reason: m.id);
        expect(m.rulesText(5), isNot(contains('{')), reason: m.id);
      }
    });

    test('all fixed vocabulary is translated', () {
      final special = {'typeless', 'stellar', 'varies'};
      void check(String key) =>
          expect(srdLabel(key, 'de'), isNot(key), reason: key);
      for (final m in srd.moves) {
        [m.time, ...m.power, ?m.attack, ?m.save, ?m.shape].forEach(check);
        if (m.range != 'distance') check(m.range);
        expect(
          typeColors.containsKey(m.type) || special.contains(m.type),
          isTrue,
          reason: m.type,
        );
      }
      const same = {'monster', 'ditto', 'mineral'};
      for (final b in catalog.species.expand(srd.formsOf)) {
        if (b.size != 'varies') check(b.size);
        [
          ...b.skills,
          ...b.savingThrows,
          ...b.speed.keys,
          ...b.senses.keys,
        ].where((k) => k != 'religion').forEach(check);
        for (final g in b.eggGroups) {
          if (!same.contains(g)) {
            expect(eggGroupLabel(g, 'de'), isNot(g), reason: g);
          }
        }
      }
      for (final c in {for (final i in srd.items) i.category}) {
        expect(itemCategoryLabel(c, 'xx'), isNotEmpty);
      }
    });
  });

  test('values match poke5e.app', () {
    final b = srd.statBlock(catalog.byKey('6')!)!;
    expect((b.ac, b.hp, b.hitDice, b.srLabel), (16, 102, 'd12', '13'));
    expect(b.speed, {'walking': 30, 'flying': 35});
    expect(StatBlock.modifier(b.attributes['int']!), -2);
    expect(srd.statBlock(catalog.byKey('1')!)!.srLabel, '1/2');
  });

  test('dice scale with the level', () {
    final dice = srd.move('absorb')!.dice!;
    expect(dice.at(1), '1d4 + MOVE');
    expect(dice.at(4), '1d4 + MOVE');
    expect(dice.at(5), '2d4 + MOVE');
    expect(dice.at(20), '4d4 + MOVE');
    expect(dice.format(), '1d4/2d4/1d12/4d4 + MOVE');
  });

  test('regional forms have German names, default forms come first', () {
    final forms = srd.formsOf(catalog.byKey('52')!);
    expect(
      [for (final f in forms) f.name('de')],
      ['Mauzi', 'Alola-Mauzi', 'Galar-Mauzi'],
    );
    expect(
      forms[1].artworkUrl(shiny: true),
      'https://poke5e.app/assets/pokemon/alolan-meowth/main-shiny.png',
    );
  });

  test('distances and prices are written the German way', () {
    expect(feetLabel(15, 'de'), '15 ft (4,5 m)');
    expect(feetLabel(30, 'de'), '30 ft (9 m)');
    expect(feetLabel(30, 'en'), '30 ft');
    expect(pokedollars(10800, 'de'), '10.800 ₽');
    expect(pokedollars(250, 'de'), '250 ₽');
  });

  test('mainline species have shiny artwork', () {
    final Species pikachu = catalog.byKey('25')!;
    expect(pikachu.hasShiny, isTrue);
    expect(pikachu.shinyArtworkUrl, endsWith('/shiny/25.png'));
  });

  testWidgets('items can be searched and explain what they do', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Mehr').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Items'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(SearchBar).last, 'überreste');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Überreste'));
    await tester.pumpAndSettle();
    expect(find.textContaining('hat 10 Ladungen'), findsOneWidget);
  });

  testWidgets('TMs can be found by number', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Mehr').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('TMs'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(SearchBar).last, 'TM 013');
    await tester.pumpAndSettle();
    expect(find.text('Eisstrahl'), findsOneWidget);
  });

  testWidgets('the dex page shows 5e values, forms and shiny artwork', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(360, 4000));
    await tester.enterText(find.byType(SearchBar), 'vulpix');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vulpix').last);
    await tester.pumpAndSettle();
    expect(find.text('D&D-5e-Werte'), findsOneWidget);
    expect(find.textContaining('Mögliche TMs'), findsOneWidget);
    expect(find.text('Generation 1 · Kanto'), findsOneWidget);

    await tester.tap(find.text('Shiny'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'Shiny')),
      isA<FilterChip>().having((c) => c.selected, 'selected', isTrue),
    );

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alola-Vulpix').last);
    await tester.pumpAndSettle();
    expect(find.text('Alola-Vulpix'), findsOneWidget);
  });
}
