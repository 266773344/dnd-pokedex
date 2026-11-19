// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Pokédex';

  @override
  String get navDex => 'Pokédex';

  @override
  String get navTools => 'Tools';

  @override
  String get navSettings => 'Settings';

  @override
  String get searchHint => 'Search name or number';

  @override
  String get allTypes => 'All types';

  @override
  String get noResults => 'No Pokémon found';

  @override
  String get selectPokemon => 'Select a Pokémon';

  @override
  String get height => 'Height';

  @override
  String get weight => 'Weight';

  @override
  String get gender => 'Gender';

  @override
  String get genderless => 'Genderless';

  @override
  String genderRatio(String male, String female) {
    return '$male % ♂\n$female % ♀';
  }

  @override
  String get types => 'Types';

  @override
  String get abilities => 'Abilities';

  @override
  String get hiddenAbility => 'hidden';

  @override
  String get baseStats => 'Base stats';

  @override
  String generation(int gen) {
    return 'Generation $gen';
  }

  @override
  String get legendary => 'Legendary';

  @override
  String get mythical => 'Mythical';

  @override
  String get noDescription => 'No description available.';

  @override
  String get typeChart => 'Type chart';

  @override
  String get typeChartSubtitle => 'What is effective against what?';

  @override
  String get defenderCalc => 'Defender calculator';

  @override
  String get defenderCalcHint => 'Pick up to two defending types';

  @override
  String get weakTo => 'Weak to';

  @override
  String get resists => 'Resists';

  @override
  String get immuneTo => 'Immune to';

  @override
  String get none => 'None';

  @override
  String get attackerVsDefender => 'Attacker ↓ / Defender →';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String get about => 'About';

  @override
  String get aboutText =>
      'Private fan app for our D&D group. Pokémon and all related names and images are the property of Nintendo, Creatures Inc. and GAME FREAK inc. Data from PokeAPI.';

  @override
  String get statHp => 'HP';

  @override
  String get statAttack => 'Attack';

  @override
  String get statDefense => 'Defense';

  @override
  String get statSpAttack => 'Sp. Atk';

  @override
  String get statSpDefense => 'Sp. Def';

  @override
  String get statSpeed => 'Speed';
}
