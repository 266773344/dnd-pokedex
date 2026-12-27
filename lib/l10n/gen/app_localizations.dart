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
  /// **'Inoffizielle, nicht-kommerzielle Fan-App für Pen-&-Paper-Runden unter Freunden. Nicht verbunden mit Nintendo, Creatures Inc., GAME FREAK inc. oder The Pokémon Company und nicht von ihnen unterstützt. Pokémon und alle zugehörigen Namen und Bilder sind Eigentum ihrer jeweiligen Inhaber. Daten von PokeAPI und poke5e.app.'**
  String get aboutText;

  /// No description provided for @aboutDiscord.
  ///
  /// In de, this message translates to:
  /// **'Fragen oder Feedback? Schreib mir auf Discord'**
  String get aboutDiscord;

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

  /// No description provided for @dmBadge.
  ///
  /// In de, this message translates to:
  /// **'DM'**
  String get dmBadge;

  /// No description provided for @dexProgress.
  ///
  /// In de, this message translates to:
  /// **'{discovered} entdeckt · {caught} gefangen'**
  String dexProgress(int discovered, int caught);

  /// No description provided for @statusFilter.
  ///
  /// In de, this message translates to:
  /// **'Status filtern'**
  String get statusFilter;

  /// No description provided for @statusAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get statusAll;

  /// No description provided for @statusSeen.
  ///
  /// In de, this message translates to:
  /// **'Gesichtet'**
  String get statusSeen;

  /// No description provided for @statusCaught.
  ///
  /// In de, this message translates to:
  /// **'Gefangen'**
  String get statusCaught;

  /// No description provided for @statusHidden.
  ///
  /// In de, this message translates to:
  /// **'Verborgen'**
  String get statusHidden;

  /// No description provided for @nothingDiscovered.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Pokémon entdeckt.\nEuer DM schaltet sie im Laufe des Abenteuers frei.'**
  String get nothingDiscovered;

  /// No description provided for @notDiscoveredYet.
  ///
  /// In de, this message translates to:
  /// **'Dieses Pokémon habt ihr noch nicht entdeckt.'**
  String get notDiscoveredYet;

  /// No description provided for @unknownEntry.
  ///
  /// In de, this message translates to:
  /// **'Über dieses Pokémon ist noch wenig bekannt …'**
  String get unknownEntry;

  /// No description provided for @hiddenFromPlayers.
  ///
  /// In de, this message translates to:
  /// **'Für Spieler noch verborgen'**
  String get hiddenFromPlayers;

  /// No description provided for @revealTitle.
  ///
  /// In de, this message translates to:
  /// **'Für die Gruppe freischalten'**
  String get revealTitle;

  /// No description provided for @revealFieldsHint.
  ///
  /// In de, this message translates to:
  /// **'Zusätzlich freigeschaltete Details:'**
  String get revealFieldsHint;

  /// No description provided for @fieldArtwork.
  ///
  /// In de, this message translates to:
  /// **'Bild'**
  String get fieldArtwork;

  /// No description provided for @fieldFlavor.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get fieldFlavor;

  /// No description provided for @fieldSize.
  ///
  /// In de, this message translates to:
  /// **'Größe & Gewicht'**
  String get fieldSize;

  /// No description provided for @fieldGender.
  ///
  /// In de, this message translates to:
  /// **'Geschlecht'**
  String get fieldGender;

  /// No description provided for @fieldAbilities.
  ///
  /// In de, this message translates to:
  /// **'Fähigkeiten'**
  String get fieldAbilities;

  /// No description provided for @fieldStats.
  ///
  /// In de, this message translates to:
  /// **'Basiswerte'**
  String get fieldStats;

  /// No description provided for @saveFailed.
  ///
  /// In de, this message translates to:
  /// **'Speichern fehlgeschlagen: {error}'**
  String saveFailed(String error);

  /// No description provided for @welcomeTitle.
  ///
  /// In de, this message translates to:
  /// **'Willkommen, Abenteurer!'**
  String get welcomeTitle;

  /// No description provided for @welcomeText.
  ///
  /// In de, this message translates to:
  /// **'Tritt der Kampagne deiner Gruppe bei oder starte als DM eine neue.'**
  String get welcomeText;

  /// No description provided for @modeJoin.
  ///
  /// In de, this message translates to:
  /// **'Beitreten'**
  String get modeJoin;

  /// No description provided for @modeCreate.
  ///
  /// In de, this message translates to:
  /// **'Neue Kampagne'**
  String get modeCreate;

  /// No description provided for @yourCharacterName.
  ///
  /// In de, this message translates to:
  /// **'Dein Name / Charaktername'**
  String get yourCharacterName;

  /// No description provided for @yourDmName.
  ///
  /// In de, this message translates to:
  /// **'Dein Name'**
  String get yourDmName;

  /// No description provided for @yourName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get yourName;

  /// No description provided for @campaignName.
  ///
  /// In de, this message translates to:
  /// **'Name der Kampagne'**
  String get campaignName;

  /// No description provided for @joinCode.
  ///
  /// In de, this message translates to:
  /// **'Beitrittscode'**
  String get joinCode;

  /// No description provided for @joinCodeHelp.
  ///
  /// In de, this message translates to:
  /// **'Bekommst du von deinem DM'**
  String get joinCodeHelp;

  /// No description provided for @recoveryCode.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellungscode'**
  String get recoveryCode;

  /// No description provided for @recoveryCodeHelp.
  ///
  /// In de, this message translates to:
  /// **'Den hast du beim Erstellen der Kampagne erhalten'**
  String get recoveryCodeHelp;

  /// No description provided for @required.
  ///
  /// In de, this message translates to:
  /// **'Pflichtfeld'**
  String get required;

  /// No description provided for @joinAction.
  ///
  /// In de, this message translates to:
  /// **'Beitreten'**
  String get joinAction;

  /// No description provided for @createAction.
  ///
  /// In de, this message translates to:
  /// **'Kampagne erstellen'**
  String get createAction;

  /// No description provided for @recoverAction.
  ///
  /// In de, this message translates to:
  /// **'DM-Zugang wiederherstellen'**
  String get recoverAction;

  /// No description provided for @recoverLink.
  ///
  /// In de, this message translates to:
  /// **'Ich bin DM und habe einen Wiederherstellungscode'**
  String get recoverLink;

  /// No description provided for @backToCreate.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get backToCreate;

  /// No description provided for @errorJoinCode.
  ///
  /// In de, this message translates to:
  /// **'Diesen Beitrittscode gibt es nicht (mehr).'**
  String get errorJoinCode;

  /// No description provided for @errorRecoveryCode.
  ///
  /// In de, this message translates to:
  /// **'Der Wiederherstellungscode ist ungültig.'**
  String get errorRecoveryCode;

  /// No description provided for @errorOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung. Bitte prüfe dein Internet.'**
  String get errorOffline;

  /// No description provided for @errorGeneric.
  ///
  /// In de, this message translates to:
  /// **'Etwas ist schiefgelaufen: {error}'**
  String errorGeneric(String error);

  /// No description provided for @recoveryDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellungscode'**
  String get recoveryDialogTitle;

  /// No description provided for @recoveryDialogText.
  ///
  /// In de, this message translates to:
  /// **'Speichere diesen Code an einem sicheren Ort und teile ihn mit niemandem. Damit bekommst du deine DM-Rechte zurück, falls du die App neu installierst oder das Handy wechselst.'**
  String get recoveryDialogText;

  /// No description provided for @recoveryDialogDone.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert'**
  String get recoveryDialogDone;

  /// No description provided for @copy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In de, this message translates to:
  /// **'Kopiert'**
  String get copied;

  /// No description provided for @campaign.
  ///
  /// In de, this message translates to:
  /// **'Kampagne'**
  String get campaign;

  /// No description provided for @youAreDm.
  ///
  /// In de, this message translates to:
  /// **'Du bist DM dieser Kampagne'**
  String get youAreDm;

  /// No description provided for @youArePlayer.
  ///
  /// In de, this message translates to:
  /// **'Du bist Spieler in dieser Kampagne'**
  String get youArePlayer;

  /// No description provided for @rename.
  ///
  /// In de, this message translates to:
  /// **'Umbenennen'**
  String get rename;

  /// No description provided for @partyMembers.
  ///
  /// In de, this message translates to:
  /// **'Gruppe ({count})'**
  String partyMembers(int count);

  /// No description provided for @you.
  ///
  /// In de, this message translates to:
  /// **'Du'**
  String get you;

  /// No description provided for @removeMember.
  ///
  /// In de, this message translates to:
  /// **'Aus der Kampagne entfernen'**
  String get removeMember;

  /// No description provided for @removeMemberConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} aus der Kampagne entfernen? Erstelle danach am besten einen neuen Beitrittscode.'**
  String removeMemberConfirm(String name);

  /// No description provided for @newJoinCode.
  ///
  /// In de, this message translates to:
  /// **'Neuer Beitrittscode'**
  String get newJoinCode;

  /// No description provided for @newJoinCodeConfirm.
  ///
  /// In de, this message translates to:
  /// **'Einen neuen Beitrittscode erstellen? Der alte funktioniert dann nicht mehr; bestehende Mitglieder bleiben dabei.'**
  String get newJoinCodeConfirm;

  /// No description provided for @recoveryCodeInfo.
  ///
  /// In de, this message translates to:
  /// **'Tippen, um einen neuen Code zu erstellen (der alte wird ungültig)'**
  String get recoveryCodeInfo;

  /// No description provided for @newRecoveryCodeConfirm.
  ///
  /// In de, this message translates to:
  /// **'Neuen Wiederherstellungscode erstellen? Der alte wird sofort ungültig.'**
  String get newRecoveryCodeConfirm;

  /// No description provided for @leaveCampaign.
  ///
  /// In de, this message translates to:
  /// **'Kampagne auf diesem Gerät verlassen'**
  String get leaveCampaign;

  /// No description provided for @leaveCampaignDmWarning.
  ///
  /// In de, this message translates to:
  /// **'Mit deinem Wiederherstellungscode kannst du jederzeit zurück.'**
  String get leaveCampaignDmWarning;

  /// No description provided for @leaveCampaignConfirm.
  ///
  /// In de, this message translates to:
  /// **'Kampagne wirklich verlassen?'**
  String get leaveCampaignConfirm;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get save;

  /// No description provided for @confirm.
  ///
  /// In de, this message translates to:
  /// **'OK'**
  String get confirm;

  /// No description provided for @removedFromCampaign.
  ///
  /// In de, this message translates to:
  /// **'Du bist nicht mehr Teil dieser Kampagne.'**
  String get removedFromCampaign;

  /// No description provided for @notifySeenTitle.
  ///
  /// In de, this message translates to:
  /// **'Neues Pokémon gesichtet!'**
  String get notifySeenTitle;

  /// No description provided for @notifyCaughtTitle.
  ///
  /// In de, this message translates to:
  /// **'Pokémon gefangen!'**
  String get notifyCaughtTitle;

  /// No description provided for @fieldCry.
  ///
  /// In de, this message translates to:
  /// **'Ruf'**
  String get fieldCry;

  /// No description provided for @playCry.
  ///
  /// In de, this message translates to:
  /// **'Ruf abspielen'**
  String get playCry;

  /// No description provided for @cryLocked.
  ///
  /// In de, this message translates to:
  /// **'Ruf noch unbekannt'**
  String get cryLocked;

  /// No description provided for @cryModern.
  ///
  /// In de, this message translates to:
  /// **'Modern'**
  String get cryModern;

  /// No description provided for @cryRetro.
  ///
  /// In de, this message translates to:
  /// **'Retro'**
  String get cryRetro;

  /// No description provided for @cryFailed.
  ///
  /// In de, this message translates to:
  /// **'Ruf konnte nicht geladen werden.'**
  String get cryFailed;

  /// No description provided for @broadcastCry.
  ///
  /// In de, this message translates to:
  /// **'Für die Gruppe abspielen'**
  String get broadcastCry;

  /// No description provided for @broadcastSent.
  ///
  /// In de, this message translates to:
  /// **'Der Ruf erklingt bei der Gruppe.'**
  String get broadcastSent;

  /// No description provided for @heardCry.
  ///
  /// In de, this message translates to:
  /// **'Ihr hört einen Ruf …'**
  String get heardCry;

  /// No description provided for @heardCryBody.
  ///
  /// In de, this message translates to:
  /// **'Irgendwo in der Nähe ist ein Pokémon.'**
  String get heardCryBody;

  /// No description provided for @soundEffects.
  ///
  /// In de, this message translates to:
  /// **'Pokédex-Töne'**
  String get soundEffects;

  /// No description provided for @soundEffectsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Beim Start und beim Ansehen eines Pokémon'**
  String get soundEffectsSubtitle;

  /// No description provided for @offlineCries.
  ///
  /// In de, this message translates to:
  /// **'Alle Rufe herunterladen'**
  String get offlineCries;

  /// No description provided for @offlineCriesSize.
  ///
  /// In de, this message translates to:
  /// **'ca. 17 MB'**
  String get offlineCriesSize;

  /// No description provided for @offlineImages.
  ///
  /// In de, this message translates to:
  /// **'Alle Bilder herunterladen'**
  String get offlineImages;

  /// No description provided for @offlineImagesSize.
  ///
  /// In de, this message translates to:
  /// **'ca. 130 MB – am besten im WLAN'**
  String get offlineImagesSize;

  /// No description provided for @offlineProgress.
  ///
  /// In de, this message translates to:
  /// **'{done} / {total}'**
  String offlineProgress(int done, int total);

  /// No description provided for @offlineDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig – alles offline verfügbar.'**
  String get offlineDone;

  /// No description provided for @newCustomSpecies.
  ///
  /// In de, this message translates to:
  /// **'Eigenes Pokémon'**
  String get newCustomSpecies;

  /// No description provided for @editCustomSpecies.
  ///
  /// In de, this message translates to:
  /// **'Pokémon bearbeiten'**
  String get editCustomSpecies;

  /// No description provided for @delete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get delete;

  /// No description provided for @deleteCustomConfirm.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ endgültig löschen? Auch die Freischaltung und deine Notizen dazu werden entfernt.'**
  String deleteCustomConfirm(String name);

  /// No description provided for @imageTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Das Bild ist zu groß. Bitte ein kleineres wählen.'**
  String get imageTooLarge;

  /// No description provided for @imageHint.
  ///
  /// In de, this message translates to:
  /// **'Tippen, um ein Bild zu wählen. PNG mit transparentem Hintergrund ergibt die schönste Silhouette.'**
  String get imageHint;

  /// No description provided for @removeImage.
  ///
  /// In de, this message translates to:
  /// **'Bild entfernen'**
  String get removeImage;

  /// No description provided for @pickAType.
  ///
  /// In de, this message translates to:
  /// **'Bitte mindestens einen Typ wählen.'**
  String get pickAType;

  /// No description provided for @invalidNumber.
  ///
  /// In de, this message translates to:
  /// **'Keine gültige Zahl'**
  String get invalidNumber;

  /// No description provided for @number.
  ///
  /// In de, this message translates to:
  /// **'Nr.'**
  String get number;

  /// No description provided for @genus.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get genus;

  /// No description provided for @genusHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Flammenkatzen-Pokémon'**
  String get genusHint;

  /// No description provided for @abilitiesHint.
  ///
  /// In de, this message translates to:
  /// **'Mit Komma trennen'**
  String get abilitiesHint;

  /// No description provided for @noCry.
  ///
  /// In de, this message translates to:
  /// **'Kein Ruf'**
  String get noCry;

  /// No description provided for @cryRecipe.
  ///
  /// In de, this message translates to:
  /// **'Aus {bases} · Tonhöhe {pitch} · Tempo {speed}'**
  String cryRecipe(String bases, String pitch, String speed);

  /// No description provided for @rollCry.
  ///
  /// In de, this message translates to:
  /// **'Würfeln'**
  String get rollCry;

  /// No description provided for @removeCry.
  ///
  /// In de, this message translates to:
  /// **'Ohne Ruf'**
  String get removeCry;

  /// No description provided for @dmNotes.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get dmNotes;

  /// No description provided for @dmNotesTitle.
  ///
  /// In de, this message translates to:
  /// **'DM-Notizen (nur für dich)'**
  String get dmNotesTitle;

  /// No description provided for @dmNotesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Tippen, um Notizen und D&D-Werte zu ergänzen.'**
  String get dmNotesEmpty;

  /// No description provided for @dndHp.
  ///
  /// In de, this message translates to:
  /// **'TP'**
  String get dndHp;

  /// No description provided for @dndAc.
  ///
  /// In de, this message translates to:
  /// **'RK'**
  String get dndAc;

  /// No description provided for @dndCr.
  ///
  /// In de, this message translates to:
  /// **'HG'**
  String get dndCr;

  /// No description provided for @dndSpeed.
  ///
  /// In de, this message translates to:
  /// **'Bewegung'**
  String get dndSpeed;

  /// No description provided for @dndAttacks.
  ///
  /// In de, this message translates to:
  /// **'Angriffe / Aktionen'**
  String get dndAttacks;

  /// No description provided for @discardChanges.
  ///
  /// In de, this message translates to:
  /// **'Ungespeicherte Änderungen verwerfen?'**
  String get discardChanges;

  /// No description provided for @keepEditing.
  ///
  /// In de, this message translates to:
  /// **'Weiter bearbeiten'**
  String get keepEditing;

  /// No description provided for @discard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get discard;

  /// No description provided for @navTeam.
  ///
  /// In de, this message translates to:
  /// **'Team'**
  String get navTeam;

  /// No description provided for @navLog.
  ///
  /// In de, this message translates to:
  /// **'Logbuch'**
  String get navLog;

  /// No description provided for @teamEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Pokémon im Team.'**
  String get teamEmpty;

  /// No description provided for @hpMinus.
  ///
  /// In de, this message translates to:
  /// **'1 TP abziehen'**
  String get hpMinus;

  /// No description provided for @hpPlus.
  ///
  /// In de, this message translates to:
  /// **'1 TP heilen'**
  String get hpPlus;

  /// No description provided for @pickSpecies.
  ///
  /// In de, this message translates to:
  /// **'Pokémon wählen'**
  String get pickSpecies;

  /// No description provided for @pickSpeciesMulti.
  ///
  /// In de, this message translates to:
  /// **'Pokémon hinzufügen'**
  String get pickSpeciesMulti;

  /// No description provided for @owner.
  ///
  /// In de, this message translates to:
  /// **'Trainer'**
  String get owner;

  /// No description provided for @nickname.
  ///
  /// In de, this message translates to:
  /// **'Spitzname'**
  String get nickname;

  /// No description provided for @maxHp.
  ///
  /// In de, this message translates to:
  /// **'Max. TP'**
  String get maxHp;

  /// No description provided for @moves.
  ///
  /// In de, this message translates to:
  /// **'Attacken'**
  String get moves;

  /// No description provided for @addEncounter.
  ///
  /// In de, this message translates to:
  /// **'Begegnung eintragen'**
  String get addEncounter;

  /// No description provided for @editEncounter.
  ///
  /// In de, this message translates to:
  /// **'Begegnung bearbeiten'**
  String get editEncounter;

  /// No description provided for @logEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Begegnungen. Euer DM trägt sie im Laufe des Abenteuers ein.'**
  String get logEmpty;

  /// No description provided for @logEmptyDm.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Begegnungen. Trage ein, wem die Gruppe begegnet ist.'**
  String get logEmptyDm;

  /// No description provided for @place.
  ///
  /// In de, this message translates to:
  /// **'Ort'**
  String get place;

  /// No description provided for @placeHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Route 3, Vertania-Wald'**
  String get placeHint;

  /// No description provided for @outcome.
  ///
  /// In de, this message translates to:
  /// **'Ausgang'**
  String get outcome;

  /// No description provided for @outcomeSeen.
  ///
  /// In de, this message translates to:
  /// **'Gesichtet'**
  String get outcomeSeen;

  /// No description provided for @outcomeFought.
  ///
  /// In de, this message translates to:
  /// **'Gekämpft'**
  String get outcomeFought;

  /// No description provided for @outcomeCaught.
  ///
  /// In de, this message translates to:
  /// **'Gefangen'**
  String get outcomeCaught;

  /// No description provided for @outcomeFled.
  ///
  /// In de, this message translates to:
  /// **'Geflohen'**
  String get outcomeFled;

  /// No description provided for @outcomeBefriended.
  ///
  /// In de, this message translates to:
  /// **'Angefreundet'**
  String get outcomeBefriended;

  /// No description provided for @revealFromEncounter.
  ///
  /// In de, this message translates to:
  /// **'Neue Pokémon im Pokédex freischalten'**
  String get revealFromEncounter;

  /// No description provided for @audienceTitle.
  ///
  /// In de, this message translates to:
  /// **'Wer sieht das?'**
  String get audienceTitle;

  /// No description provided for @audienceVisibleTo.
  ///
  /// In de, this message translates to:
  /// **'Sichtbar für'**
  String get audienceVisibleTo;

  /// No description provided for @audienceAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get audienceAll;

  /// No description provided for @audienceNobody.
  ///
  /// In de, this message translates to:
  /// **'Niemand'**
  String get audienceNobody;

  /// No description provided for @audienceSome.
  ///
  /// In de, this message translates to:
  /// **'Nur bestimmte Spieler'**
  String get audienceSome;

  /// No description provided for @audienceSomeHint.
  ///
  /// In de, this message translates to:
  /// **'Z. B. wenn sich die Gruppe getrennt hat'**
  String get audienceSomeHint;

  /// No description provided for @audienceNoPlayers.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Spieler beigetreten.'**
  String get audienceNoPlayers;

  /// No description provided for @broadcastToAll.
  ///
  /// In de, this message translates to:
  /// **'Für alle abspielen'**
  String get broadcastToAll;

  /// No description provided for @broadcastToSome.
  ///
  /// In de, this message translates to:
  /// **'Für bestimmte Spieler …'**
  String get broadcastToSome;

  /// No description provided for @navMap.
  ///
  /// In de, this message translates to:
  /// **'Karte'**
  String get navMap;

  /// No description provided for @navMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get navMore;

  /// No description provided for @edit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get edit;

  /// No description provided for @description.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get description;

  /// No description provided for @mapNames.
  ///
  /// In de, this message translates to:
  /// **'Namen anzeigen'**
  String get mapNames;

  /// No description provided for @mapEdit.
  ///
  /// In de, this message translates to:
  /// **'Karte bearbeiten'**
  String get mapEdit;

  /// No description provided for @mapEditHint.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf die Karte, um eine Stelle zu benennen. Namen lassen sich verschieben.'**
  String get mapEditHint;

  /// No description provided for @mapEmptyDm.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf den Stift, um Orte zu benennen, und auf die Stecknadel, um die Gruppe auf die Karte zu setzen.'**
  String get mapEmptyDm;

  /// No description provided for @mapNobodyHint.
  ///
  /// In de, this message translates to:
  /// **'Ohne Auswahl bleibt es für alle Spieler unentdeckt.'**
  String get mapNobodyHint;

  /// No description provided for @mapMetHere.
  ///
  /// In de, this message translates to:
  /// **'Begegnungen hier'**
  String get mapMetHere;

  /// No description provided for @mapYouAreHere.
  ///
  /// In de, this message translates to:
  /// **'Ihr seid hier'**
  String get mapYouAreHere;

  /// No description provided for @mapGroupHere.
  ///
  /// In de, this message translates to:
  /// **'Hier: {names}'**
  String mapGroupHere(String names);

  /// No description provided for @mapRemoveParty.
  ///
  /// In de, this message translates to:
  /// **'Gruppe von der Karte nehmen'**
  String get mapRemoveParty;

  /// No description provided for @mapDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ löschen?'**
  String mapDeleteTitle(String name);

  /// No description provided for @mapDeleteBody.
  ///
  /// In de, this message translates to:
  /// **'Begegnungen an diesem Ort bleiben erhalten.'**
  String get mapDeleteBody;

  /// No description provided for @mapNewPlace.
  ///
  /// In de, this message translates to:
  /// **'Neuer Ort'**
  String get mapNewPlace;

  /// No description provided for @mapEditPlace.
  ///
  /// In de, this message translates to:
  /// **'Ort bearbeiten'**
  String get mapEditPlace;

  /// No description provided for @mapPlaceName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get mapPlaceName;

  /// No description provided for @mapFit.
  ///
  /// In de, this message translates to:
  /// **'Ganze Karte'**
  String get mapFit;

  /// No description provided for @pickTrainerIcon.
  ///
  /// In de, this message translates to:
  /// **'Dein Symbol auf der Karte'**
  String get pickTrainerIcon;

  /// No description provided for @mapShowParty.
  ///
  /// In de, this message translates to:
  /// **'Zur Gruppe'**
  String get mapShowParty;

  /// No description provided for @mapPlaceParty.
  ///
  /// In de, this message translates to:
  /// **'Gruppe auf die Karte setzen'**
  String get mapPlaceParty;

  /// No description provided for @mapDragPin.
  ///
  /// In de, this message translates to:
  /// **'Zieh die Nadel, um die Gruppe zu bewegen.'**
  String get mapDragPin;

  /// No description provided for @mapSplit.
  ///
  /// In de, this message translates to:
  /// **'Spieler abspalten …'**
  String get mapSplit;

  /// No description provided for @mapGather.
  ///
  /// In de, this message translates to:
  /// **'Alle hier sammeln'**
  String get mapGather;

  /// No description provided for @logEncounters.
  ///
  /// In de, this message translates to:
  /// **'Begegnungen'**
  String get logEncounters;

  /// No description provided for @logQuests.
  ///
  /// In de, this message translates to:
  /// **'Aufträge'**
  String get logQuests;

  /// No description provided for @questAdd.
  ///
  /// In de, this message translates to:
  /// **'Auftrag eintragen'**
  String get questAdd;

  /// No description provided for @questNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Eintrag'**
  String get questNew;

  /// No description provided for @questEdit.
  ///
  /// In de, this message translates to:
  /// **'Eintrag bearbeiten'**
  String get questEdit;

  /// No description provided for @questTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get questTitle;

  /// No description provided for @questKindQuest.
  ///
  /// In de, this message translates to:
  /// **'Auftrag'**
  String get questKindQuest;

  /// No description provided for @questKindRumor.
  ///
  /// In de, this message translates to:
  /// **'Gerücht'**
  String get questKindRumor;

  /// No description provided for @questOpen.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get questOpen;

  /// No description provided for @questDone.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get questDone;

  /// No description provided for @questFailed.
  ///
  /// In de, this message translates to:
  /// **'Gescheitert'**
  String get questFailed;

  /// No description provided for @questsOpen.
  ///
  /// In de, this message translates to:
  /// **'Offene Aufträge'**
  String get questsOpen;

  /// No description provided for @questsRumors.
  ///
  /// In de, this message translates to:
  /// **'Gerüchte'**
  String get questsRumors;

  /// No description provided for @questsFinished.
  ///
  /// In de, this message translates to:
  /// **'Abgeschlossen ({count})'**
  String questsFinished(int count);

  /// No description provided for @questsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Aufträge. Haltet die Ohren offen!'**
  String get questsEmpty;

  /// No description provided for @questsEmptyDm.
  ///
  /// In de, this message translates to:
  /// **'Noch leer. Trag Aufträge und Gerüchte ein, die die Gruppe aufschnappt.'**
  String get questsEmptyDm;

  /// No description provided for @questDraft.
  ///
  /// In de, this message translates to:
  /// **'Entwurf – noch für niemanden sichtbar'**
  String get questDraft;

  /// No description provided for @questDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ löschen?'**
  String questDeleteTitle(String title);

  /// No description provided for @notifyQuestTitle.
  ///
  /// In de, this message translates to:
  /// **'Logbuch'**
  String get notifyQuestTitle;

  /// No description provided for @notifyNewQuest.
  ///
  /// In de, this message translates to:
  /// **'Neuer Auftrag: {title}'**
  String notifyNewQuest(String title);

  /// No description provided for @notifyNewRumor.
  ///
  /// In de, this message translates to:
  /// **'Neues Gerücht: {title}'**
  String notifyNewRumor(String title);

  /// No description provided for @notifyQuestDone.
  ///
  /// In de, this message translates to:
  /// **'Auftrag erledigt: {title}'**
  String notifyQuestDone(String title);

  /// No description provided for @notifyQuestFailed.
  ///
  /// In de, this message translates to:
  /// **'Auftrag gescheitert: {title}'**
  String notifyQuestFailed(String title);

  /// No description provided for @showJoinQr.
  ///
  /// In de, this message translates to:
  /// **'QR-Code zeigen'**
  String get showJoinQr;

  /// No description provided for @joinQrHint.
  ///
  /// In de, this message translates to:
  /// **'Neue Spieler scannen den Code auf dem Startbildschirm.'**
  String get joinQrHint;

  /// No description provided for @scanJoinQr.
  ///
  /// In de, this message translates to:
  /// **'QR-Code scannen'**
  String get scanJoinQr;

  /// No description provided for @scanHint.
  ///
  /// In de, this message translates to:
  /// **'Halte die Kamera auf den QR-Code deines DMs.'**
  String get scanHint;

  /// No description provided for @scanWrongCode.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein Beitrittscode für diese App.'**
  String get scanWrongCode;

  /// No description provided for @cameraDenied.
  ///
  /// In de, this message translates to:
  /// **'Ohne Kamerazugriff kann nicht gescannt werden. Gib den Code einfach von Hand ein.'**
  String get cameraDenied;

  /// No description provided for @cameraError.
  ///
  /// In de, this message translates to:
  /// **'Die Kamera konnte nicht gestartet werden.'**
  String get cameraError;

  /// No description provided for @close.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get close;

  /// No description provided for @shinyShow.
  ///
  /// In de, this message translates to:
  /// **'Shiny anzeigen'**
  String get shinyShow;

  /// No description provided for @shinyHide.
  ///
  /// In de, this message translates to:
  /// **'Normale Farben anzeigen'**
  String get shinyHide;

  /// No description provided for @shiny.
  ///
  /// In de, this message translates to:
  /// **'Shiny'**
  String get shiny;

  /// No description provided for @shinyImage.
  ///
  /// In de, this message translates to:
  /// **'Shiny-Bild'**
  String get shinyImage;

  /// No description provided for @shinyImageAdd.
  ///
  /// In de, this message translates to:
  /// **'Shiny-Bild wählen'**
  String get shinyImageAdd;

  /// No description provided for @shinyImageRemove.
  ///
  /// In de, this message translates to:
  /// **'Shiny-Bild entfernen'**
  String get shinyImageRemove;

  /// No description provided for @offlineShinies.
  ///
  /// In de, this message translates to:
  /// **'Alle Shiny-Bilder herunterladen'**
  String get offlineShinies;

  /// No description provided for @region.
  ///
  /// In de, this message translates to:
  /// **'Region'**
  String get region;

  /// No description provided for @allRegions.
  ///
  /// In de, this message translates to:
  /// **'Alle Regionen'**
  String get allRegions;

  /// No description provided for @noRegion.
  ///
  /// In de, this message translates to:
  /// **'Keine Region'**
  String get noRegion;

  /// No description provided for @regions.
  ///
  /// In de, this message translates to:
  /// **'Regionen'**
  String get regions;

  /// No description provided for @regionsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Eigene Regionen für Fakemon anlegen'**
  String get regionsSubtitle;

  /// No description provided for @manageRegions.
  ///
  /// In de, this message translates to:
  /// **'Eigene Regionen verwalten'**
  String get manageRegions;

  /// No description provided for @newRegion.
  ///
  /// In de, this message translates to:
  /// **'Neue Region'**
  String get newRegion;

  /// No description provided for @regionName.
  ///
  /// In de, this message translates to:
  /// **'Name der Region'**
  String get regionName;

  /// No description provided for @noCustomRegions.
  ///
  /// In de, this message translates to:
  /// **'Noch keine eigenen Regionen. Lege eine an und weise sie deinen eigenen Pokémon im Editor zu.'**
  String get noCustomRegions;

  /// No description provided for @deleteRegionConfirm.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ löschen? Pokémon aus dieser Region bleiben erhalten, haben dann aber keine Region mehr.'**
  String deleteRegionConfirm(String name);

  /// No description provided for @regionPokemonCount.
  ///
  /// In de, this message translates to:
  /// **'{count} Pokémon'**
  String regionPokemonCount(int count);

  /// No description provided for @items.
  ///
  /// In de, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @itemsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Items mit Wirkung und Preis'**
  String get itemsSubtitle;

  /// No description provided for @searchItems.
  ///
  /// In de, this message translates to:
  /// **'Item suchen'**
  String get searchItems;

  /// No description provided for @movesSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Attacken mit Schaden, Reichweite und AP'**
  String get movesSubtitle;

  /// No description provided for @searchMoves.
  ///
  /// In de, this message translates to:
  /// **'Attacke suchen'**
  String get searchMoves;

  /// No description provided for @tms.
  ///
  /// In de, this message translates to:
  /// **'TMs'**
  String get tms;

  /// No description provided for @tmsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Alle TMs mit Preis und Attacke'**
  String get tmsSubtitle;

  /// No description provided for @allCategories.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get allCategories;

  /// No description provided for @nothingFound.
  ///
  /// In de, this message translates to:
  /// **'Nichts gefunden'**
  String get nothingFound;

  /// No description provided for @notForSale.
  ///
  /// In de, this message translates to:
  /// **'Unverkäuflich'**
  String get notForSale;

  /// No description provided for @add.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get add;

  /// No description provided for @sourceLearnable.
  ///
  /// In de, this message translates to:
  /// **'Per Level'**
  String get sourceLearnable;

  /// No description provided for @sourceTm.
  ///
  /// In de, this message translates to:
  /// **'TMs'**
  String get sourceTm;

  /// No description provided for @sourceEgg.
  ///
  /// In de, this message translates to:
  /// **'Ei'**
  String get sourceEgg;

  /// No description provided for @sourceAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get sourceAll;

  /// No description provided for @moveTime.
  ///
  /// In de, this message translates to:
  /// **'Zeit'**
  String get moveTime;

  /// No description provided for @movePower.
  ///
  /// In de, this message translates to:
  /// **'Attackenkraft'**
  String get movePower;

  /// No description provided for @moveRange.
  ///
  /// In de, this message translates to:
  /// **'Reichweite'**
  String get moveRange;

  /// No description provided for @moveDuration.
  ///
  /// In de, this message translates to:
  /// **'Dauer'**
  String get moveDuration;

  /// No description provided for @movePp.
  ///
  /// In de, this message translates to:
  /// **'AP'**
  String get movePp;

  /// No description provided for @moveDamage.
  ///
  /// In de, this message translates to:
  /// **'Schaden'**
  String get moveDamage;

  /// No description provided for @moveHealing.
  ///
  /// In de, this message translates to:
  /// **'Heilung'**
  String get moveHealing;

  /// No description provided for @moveReduction.
  ///
  /// In de, this message translates to:
  /// **'Verringerung'**
  String get moveReduction;

  /// No description provided for @moveSave.
  ///
  /// In de, this message translates to:
  /// **'Rettungswurf'**
  String get moveSave;

  /// No description provided for @moveAttack.
  ///
  /// In de, this message translates to:
  /// **'Angriff'**
  String get moveAttack;

  /// No description provided for @moveArea.
  ///
  /// In de, this message translates to:
  /// **'Bereich'**
  String get moveArea;

  /// No description provided for @damageTiers.
  ///
  /// In de, this message translates to:
  /// **'Würfel ab Level 1/5/10/17'**
  String get damageTiers;

  /// No description provided for @higherLevels.
  ///
  /// In de, this message translates to:
  /// **'Höhere Level'**
  String get higherLevels;

  /// No description provided for @rulesInEnglish.
  ///
  /// In de, this message translates to:
  /// **'D&D-Regeltext (Englisch)'**
  String get rulesInEnglish;

  /// No description provided for @values5e.
  ///
  /// In de, this message translates to:
  /// **'D&D-5e-Werte'**
  String get values5e;

  /// No description provided for @form.
  ///
  /// In de, this message translates to:
  /// **'Form'**
  String get form;

  /// No description provided for @size5e.
  ///
  /// In de, this message translates to:
  /// **'Größe'**
  String get size5e;

  /// No description provided for @hitDice.
  ///
  /// In de, this message translates to:
  /// **'Trefferwürfel'**
  String get hitDice;

  /// No description provided for @minLevel.
  ///
  /// In de, this message translates to:
  /// **'Mindestlevel'**
  String get minLevel;

  /// No description provided for @skills.
  ///
  /// In de, this message translates to:
  /// **'Fertigkeiten'**
  String get skills;

  /// No description provided for @savingThrows.
  ///
  /// In de, this message translates to:
  /// **'Rettungswürfe'**
  String get savingThrows;

  /// No description provided for @senses.
  ///
  /// In de, this message translates to:
  /// **'Sinne'**
  String get senses;

  /// No description provided for @eggGroups.
  ///
  /// In de, this message translates to:
  /// **'Ei-Gruppen'**
  String get eggGroups;

  /// No description provided for @hpShort.
  ///
  /// In de, this message translates to:
  /// **'TP'**
  String get hpShort;

  /// No description provided for @srShort.
  ///
  /// In de, this message translates to:
  /// **'SR'**
  String get srShort;

  /// No description provided for @learnableMoves.
  ///
  /// In de, this message translates to:
  /// **'Attacken per Level'**
  String get learnableMoves;

  /// No description provided for @eggMoves.
  ///
  /// In de, this message translates to:
  /// **'Ei-Attacken'**
  String get eggMoves;

  /// No description provided for @possibleTms.
  ///
  /// In de, this message translates to:
  /// **'Mögliche TMs'**
  String get possibleTms;

  /// No description provided for @fromLevel.
  ///
  /// In de, this message translates to:
  /// **'Ab Level {level}'**
  String fromLevel(int level);

  /// No description provided for @startMoves.
  ///
  /// In de, this message translates to:
  /// **'Start-Attacken'**
  String get startMoves;

  /// No description provided for @bag.
  ///
  /// In de, this message translates to:
  /// **'Beutel'**
  String get bag;

  /// No description provided for @bagEmpty.
  ///
  /// In de, this message translates to:
  /// **'Der Beutel ist leer.'**
  String get bagEmpty;

  /// No description provided for @bagCount.
  ///
  /// In de, this message translates to:
  /// **'{count} Items'**
  String bagCount(int count);

  /// No description provided for @addItem.
  ///
  /// In de, this message translates to:
  /// **'Item hinzufügen'**
  String get addItem;

  /// No description provided for @addPokemon.
  ///
  /// In de, this message translates to:
  /// **'Pokémon hinzufügen'**
  String get addPokemon;

  /// No description provided for @noPlayers.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Spieler dabei. Lade sie mit dem Beitrittscode ein (Mehr → Kampagne).'**
  String get noPlayers;

  /// No description provided for @teamLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Team-Daten konnten nicht geladen werden: {error}'**
  String teamLoadFailed(String error);

  /// No description provided for @formerTrainer.
  ///
  /// In de, this message translates to:
  /// **'Ehemaliger Trainer'**
  String get formerTrainer;

  /// No description provided for @transferAll.
  ///
  /// In de, this message translates to:
  /// **'Alles übertragen an …'**
  String get transferAll;

  /// No description provided for @levelLabel.
  ///
  /// In de, this message translates to:
  /// **'Level {level}'**
  String levelLabel(int level);

  /// No description provided for @heldItem.
  ///
  /// In de, this message translates to:
  /// **'Getragenes Item'**
  String get heldItem;

  /// No description provided for @noHeldItem.
  ///
  /// In de, this message translates to:
  /// **'Kein Item'**
  String get noHeldItem;

  /// No description provided for @removeItem.
  ///
  /// In de, this message translates to:
  /// **'Item entfernen'**
  String get removeItem;

  /// No description provided for @knownMoves.
  ///
  /// In de, this message translates to:
  /// **'Attacken ({count})'**
  String knownMoves(int count);

  /// No description provided for @addMove.
  ///
  /// In de, this message translates to:
  /// **'Attacke hinzufügen'**
  String get addMove;

  /// No description provided for @noMoves.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Attacken gewählt.'**
  String get noMoves;

  /// No description provided for @removeMove.
  ///
  /// In de, this message translates to:
  /// **'Attacke entfernen'**
  String get removeMove;

  /// No description provided for @manyMovesHint.
  ///
  /// In de, this message translates to:
  /// **'Normalerweise kennt ein Pokémon höchstens vier Attacken.'**
  String get manyMovesHint;

  /// No description provided for @release.
  ///
  /// In de, this message translates to:
  /// **'Freilassen'**
  String get release;

  /// No description provided for @releaseConfirm.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ wirklich freilassen? Das kann nicht rückgängig gemacht werden.'**
  String releaseConfirm(String name);

  /// No description provided for @pokemonGone.
  ///
  /// In de, this message translates to:
  /// **'Dieses Pokémon ist nicht mehr im Team.'**
  String get pokemonGone;

  /// No description provided for @more.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get more;

  /// No description provided for @less.
  ///
  /// In de, this message translates to:
  /// **'Weniger'**
  String get less;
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
