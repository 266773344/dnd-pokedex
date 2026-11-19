import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/data/models/poke_type.dart';
import 'package:pokedex/data/repositories/catalog_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TypeChart chart;

  setUpAll(() async {
    chart = (await Catalog.load(rootBundle)).typeChart;
  });

  test('has the 18 mainline types', () {
    expect(chart.types, hasLength(18));
  });

  test('single-type multipliers', () {
    expect(chart.multiplier('water', 'fire'), 2);
    expect(chart.multiplier('fire', 'water'), 0.5);
    expect(chart.multiplier('normal', 'ghost'), 0);
    expect(chart.multiplier('normal', 'normal'), 1);
  });

  test('dual-type multipliers stack', () {
    // Grass/Poison (Bulbasaur): Fire 2×, Psychic 2×, Grass ¼×.
    expect(chart.against('fire', ['grass', 'poison']), 2);
    expect(chart.against('grass', ['grass', 'poison']), 0.25);
    // Ground vs Fire/Rock: 4×.
    expect(chart.against('ground', ['fire', 'rock']), 4);
    // Electric vs Water/Ground: immune.
    expect(chart.against('electric', ['water', 'ground']), 0);
  });

  test('defensive profile covers every attacking type', () {
    final profile = chart.defensiveProfile(['steel', 'fairy']);
    expect(profile, hasLength(18));
    expect(profile['dragon'], 0);
    expect(profile['ground'], 2);
  });
}
