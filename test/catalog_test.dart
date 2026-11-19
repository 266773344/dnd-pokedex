import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/data/repositories/catalog_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Catalog catalog;

  setUpAll(() async {
    catalog = await Catalog.load(rootBundle);
  });

  test('loads all species with German names', () {
    expect(catalog.species.length, greaterThanOrEqualTo(1025));
    final bulbasaur = catalog.byKey('1')!;
    expect(bulbasaur.name('de'), 'Bisasam');
    expect(bulbasaur.name('en'), 'Bulbasaur');
    expect(bulbasaur.types, ['grass', 'poison']);
    expect(bulbasaur.heightM, 0.7);
    expect(bulbasaur.weightKg, 6.9);
    expect(bulbasaur.femaleRatio, 0.125);
  });

  test('genderless species', () {
    expect(catalog.byKey('81')!.genderless, isTrue); // Magnemite
  });

  test('missing German text falls back to English', () {
    for (final s in catalog.species) {
      expect(s.name('de'), isNotEmpty, reason: '#${s.number}');
    }
  });

  test('search matches names in any language and dex numbers', () {
    final pikachu = catalog.byKey('25')!;
    expect(pikachu.matches('pika'), isTrue);
    expect(pikachu.matches('#25'), isTrue);
    expect(pikachu.matches('26'), isFalse);
    final charmander = catalog.byKey('4')!;
    expect(charmander.matches('glumanda'), isTrue);
    expect(charmander.matches('charm'), isTrue);
  });

  test('ability names are localized', () {
    expect(catalog.abilityName('overgrow', 'de'), 'Notdünger');
  });
}
