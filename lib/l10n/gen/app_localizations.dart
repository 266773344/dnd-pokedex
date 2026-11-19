import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'Pokédex'**
  String get appTitle;

  /// No description provided for @navDex.
  ///
  /// In de, this message translates to:
  /// **'Pokédex'**
  String get navDex;

  /// No description provided for @navTools.
  ///
  /// In de, this message translates to:
  /// **'Werkzeuge'**
  String get navTools;

  /// No description provided for @navSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get navSettings;

  /// No description provided for @searchHint.
  ///
  /// In de, this message translates to:
  /// **'Name oder Nummer suchen'**
  String get searchHint;

  /// No description provided for @allTypes.
  ///
  /// In de, this message translates to:
  /// **'Alle Typen'**
  String get allTypes;

  /// No description provided for @noResults.
  ///
  /// In de, this message translates to:
  /// **'Keine Pokémon gefunden'**
  String get noResults;

  /// No description provided for @selectPokemon.
  ///
  /// In de, this message translates to:
  /// **'Wähle ein Pokémon aus'**
  String get selectPokemon;

  /// No description provided for @height.
  ///
  /// In de, this message translates to:
  /// **'Größe'**
  String get height;

  /// No description provided for @weight.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get weight;

  /// No description provided for @gender.
  ///
  /// In de, this message translates to:
  /// **'Geschlecht'**
  String get gender;

  /// No description provided for @genderless.
  ///
  /// In de, this message translates to:
  /// **'Geschlechtslos'**
  String get genderless;

  /// No description provided for @genderRatio.
  ///
  /// In de, this message translates to:
  /// **'{male} % ♂\n{female} % ♀'**
  String genderRatio(String male, String female);

  /// No description provided for @types.
  ///
  /// In de, this message translates to:
  /// **'Typen'**
  String get types;

  /// No description provided for @abilities.
  ///
  /// In de, this message translates to:
  /// **'Fähigkeiten'**
  String get abilities;

  /// No description provided for @hiddenAbility.
  ///
  /// In de, this message translates to:
  /// **'versteckt'**
  String get hiddenAbility;

  /// No description provided for @baseStats.
  ///
  /// In de, this message translates to:
  /// **'Basiswerte'**
  String get baseStats;

  /// No description provided for @generation.
  ///
  /// In de, this message translates to:
  /// **'Generation {gen}'**
  String generation(int gen);

  /// No description provided for @legendary.
  ///
  /// In de, this message translates to:
  /// **'Legendär'**
  String get legendary;

  /// No description provided for @mythical.
  ///
  /// In de, this message translates to:
  /// **'Mysteriös'**
  String get mythical;

  /// No description provided for @noDescription.
  ///
  /// In de, this message translates to:
  /// **'Keine Beschreibung vorhanden.'**
  String get noDescription;

  /// No description provided for @typeChart.
  ///
  /// In de, this message translates to:
  /// **'Typen-Tabelle'**
  String get typeChart;

  /// No description provided for @typeChartSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Wer ist gegen wen effektiv?'**
  String get typeChartSubtitle;

  /// No description provided for @defenderCalc.
  ///
  /// In de, this message translates to:
  /// **'Verteidiger-Rechner'**
  String get defenderCalc;

  /// No description provided for @defenderCalcHint.
  ///
  /// In de, this message translates to:
  /// **'Wähle bis zu zwei Typen des Verteidigers'**
  String get defenderCalcHint;

  /// No description provided for @weakTo.
  ///
  /// In de, this message translates to:
  /// **'Schwach gegen'**
  String get weakTo;

  /// No description provided for @resists.
  ///
  /// In de, this message translates to:
  /// **'Resistent gegen'**
  String get resists;

  /// No description provided for @immuneTo.
  ///
  /// In de, this message translates to:
  /// **'Immun gegen'**
  String get immuneTo;

  /// No description provided for @none.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get none;

  /// No description provided for @attackerVsDefender.
  ///
  /// In de, this message translates to:
  /// **'Angreifer ↓ / Verteidiger →'**
  String get attackerVsDefender;

  /// No description provided for @language.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In de, this message translates to:
  /// **'Systemsprache'**
  String get languageSystem;

  /// No description provided for @about.
  ///
  /// In de, this message translates to:
  /// **'Über'**
  String get about;

  /// No description provided for @aboutText.
  ///
  /// In de, this message translates to:
  /// **'Private Fan-App für unsere D&D-Gruppe. Pokémon und alle zugehörigen Namen und Bilder sind Eigentum von Nintendo, Creatures Inc. und GAME FREAK inc. Daten von PokeAPI.'**
  String get aboutText;

  /// No description provided for @statHp.
  ///
  /// In de, this message translates to:
  /// **'KP'**
  String get statHp;

  /// No description provided for @statAttack.
  ///
  /// In de, this message translates to:
  /// **'Angriff'**
  String get statAttack;

  /// No description provided for @statDefense.
  ///
  /// In de, this message translates to:
  /// **'Verteidigung'**
  String get statDefense;

  /// No description provided for @statSpAttack.
  ///
  /// In de, this message translates to:
  /// **'Sp.-Angriff'**
  String get statSpAttack;

  /// No description provided for @statSpDefense.
  ///
  /// In de, this message translates to:
  /// **'Sp.-Verteidigung'**
  String get statSpDefense;

  /// No description provided for @statSpeed.
  ///
  /// In de, this message translates to:
  /// **'Initiative'**
  String get statSpeed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
