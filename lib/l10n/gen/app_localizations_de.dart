// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Pokédex';

  @override
  String get navDex => 'Pokédex';

  @override
  String get navTools => 'Werkzeuge';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get searchHint => 'Name oder Nummer suchen';

  @override
  String get allTypes => 'Alle Typen';

  @override
  String get noResults => 'Keine Pokémon gefunden';

  @override
  String get selectPokemon => 'Wähle ein Pokémon aus';

  @override
  String get height => 'Größe';

  @override
  String get weight => 'Gewicht';

  @override
  String get gender => 'Geschlecht';

  @override
  String get genderless => 'Geschlechtslos';

  @override
  String genderRatio(String male, String female) {
    return '$male % ♂\n$female % ♀';
  }

  @override
  String get types => 'Typen';

  @override
  String get abilities => 'Fähigkeiten';

  @override
  String get hiddenAbility => 'versteckt';

  @override
  String get baseStats => 'Basiswerte';

  @override
  String generation(int gen) {
    return 'Generation $gen';
  }

  @override
  String get legendary => 'Legendär';

  @override
  String get mythical => 'Mysteriös';

  @override
  String get noDescription => 'Keine Beschreibung vorhanden.';

  @override
  String get typeChart => 'Typen-Tabelle';

  @override
  String get typeChartSubtitle => 'Wer ist gegen wen effektiv?';

  @override
  String get defenderCalc => 'Verteidiger-Rechner';

  @override
  String get defenderCalcHint => 'Wähle bis zu zwei Typen des Verteidigers';

  @override
  String get weakTo => 'Schwach gegen';

  @override
  String get resists => 'Resistent gegen';

  @override
  String get immuneTo => 'Immun gegen';

  @override
  String get none => 'Keine';

  @override
  String get attackerVsDefender => 'Angreifer ↓ / Verteidiger →';

  @override
  String get language => 'Sprache';

  @override
  String get languageSystem => 'Systemsprache';

  @override
  String get about => 'Über';

  @override
  String get aboutText =>
      'Private Fan-App für unsere D&D-Gruppe. Pokémon und alle zugehörigen Namen und Bilder sind Eigentum von Nintendo, Creatures Inc. und GAME FREAK inc. Daten von PokeAPI.';

  @override
  String get statHp => 'KP';

  @override
  String get statAttack => 'Angriff';

  @override
  String get statDefense => 'Verteidigung';

  @override
  String get statSpAttack => 'Sp.-Angriff';

  @override
  String get statSpDefense => 'Sp.-Verteidigung';

  @override
  String get statSpeed => 'Initiative';
}
