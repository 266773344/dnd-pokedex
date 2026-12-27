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
      'Inoffizielle, nicht-kommerzielle Fan-App für Pen-&-Paper-Runden unter Freunden. Nicht verbunden mit Nintendo, Creatures Inc., GAME FREAK inc. oder The Pokémon Company und nicht von ihnen unterstützt. Pokémon und alle zugehörigen Namen und Bilder sind Eigentum ihrer jeweiligen Inhaber. Daten von PokeAPI und poke5e.app.';

  @override
  String get aboutDiscord => 'Fragen oder Feedback? Schreib mir auf Discord';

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

  @override
  String get dmBadge => 'DM';

  @override
  String dexProgress(int discovered, int caught) {
    return '$discovered entdeckt · $caught gefangen';
  }

  @override
  String get statusFilter => 'Status filtern';

  @override
  String get statusAll => 'Alle';

  @override
  String get statusSeen => 'Gesichtet';

  @override
  String get statusCaught => 'Gefangen';

  @override
  String get statusHidden => 'Verborgen';

  @override
  String get nothingDiscovered =>
      'Noch keine Pokémon entdeckt.\nEuer DM schaltet sie im Laufe des Abenteuers frei.';

  @override
  String get notDiscoveredYet => 'Dieses Pokémon habt ihr noch nicht entdeckt.';

  @override
  String get unknownEntry => 'Über dieses Pokémon ist noch wenig bekannt …';

  @override
  String get hiddenFromPlayers => 'Für Spieler noch verborgen';

  @override
  String get revealTitle => 'Für die Gruppe freischalten';

  @override
  String get revealFieldsHint => 'Zusätzlich freigeschaltete Details:';

  @override
  String get fieldArtwork => 'Bild';

  @override
  String get fieldFlavor => 'Beschreibung';

  @override
  String get fieldSize => 'Größe & Gewicht';

  @override
  String get fieldGender => 'Geschlecht';

  @override
  String get fieldAbilities => 'Fähigkeiten';

  @override
  String get fieldStats => 'Basiswerte';

  @override
  String saveFailed(String error) {
    return 'Speichern fehlgeschlagen: $error';
  }

  @override
  String get welcomeTitle => 'Willkommen, Abenteurer!';

  @override
  String get welcomeText =>
      'Tritt der Kampagne deiner Gruppe bei oder starte als DM eine neue.';

  @override
  String get modeJoin => 'Beitreten';

  @override
  String get modeCreate => 'Neue Kampagne';

  @override
  String get yourCharacterName => 'Dein Name / Charaktername';

  @override
  String get yourDmName => 'Dein Name';

  @override
  String get yourName => 'Name';

  @override
  String get campaignName => 'Name der Kampagne';

  @override
  String get joinCode => 'Beitrittscode';

  @override
  String get joinCodeHelp => 'Bekommst du von deinem DM';

  @override
  String get recoveryCode => 'Wiederherstellungscode';

  @override
  String get recoveryCodeHelp =>
      'Den hast du beim Erstellen der Kampagne erhalten';

  @override
  String get required => 'Pflichtfeld';

  @override
  String get joinAction => 'Beitreten';

  @override
  String get createAction => 'Kampagne erstellen';

  @override
  String get recoverAction => 'DM-Zugang wiederherstellen';

  @override
  String get recoverLink => 'Ich bin DM und habe einen Wiederherstellungscode';

  @override
  String get backToCreate => 'Zurück';

  @override
  String get errorJoinCode => 'Diesen Beitrittscode gibt es nicht (mehr).';

  @override
  String get errorRecoveryCode => 'Der Wiederherstellungscode ist ungültig.';

  @override
  String get errorOffline => 'Keine Verbindung. Bitte prüfe dein Internet.';

  @override
  String errorGeneric(String error) {
    return 'Etwas ist schiefgelaufen: $error';
  }

  @override
  String get recoveryDialogTitle => 'Wiederherstellungscode';

  @override
  String get recoveryDialogText =>
      'Speichere diesen Code an einem sicheren Ort und teile ihn mit niemandem. Damit bekommst du deine DM-Rechte zurück, falls du die App neu installierst oder das Handy wechselst.';

  @override
  String get recoveryDialogDone => 'Gespeichert';

  @override
  String get copy => 'Kopieren';

  @override
  String get copied => 'Kopiert';

  @override
  String get campaign => 'Kampagne';

  @override
  String get youAreDm => 'Du bist DM dieser Kampagne';

  @override
  String get youArePlayer => 'Du bist Spieler in dieser Kampagne';

  @override
  String get rename => 'Umbenennen';

  @override
  String partyMembers(int count) {
    return 'Gruppe ($count)';
  }

  @override
  String get you => 'Du';

  @override
  String get removeMember => 'Aus der Kampagne entfernen';

  @override
  String removeMemberConfirm(String name) {
    return '$name aus der Kampagne entfernen? Erstelle danach am besten einen neuen Beitrittscode.';
  }

  @override
  String get newJoinCode => 'Neuer Beitrittscode';

  @override
  String get newJoinCodeConfirm =>
      'Einen neuen Beitrittscode erstellen? Der alte funktioniert dann nicht mehr; bestehende Mitglieder bleiben dabei.';

  @override
  String get recoveryCodeInfo =>
      'Tippen, um einen neuen Code zu erstellen (der alte wird ungültig)';

  @override
  String get newRecoveryCodeConfirm =>
      'Neuen Wiederherstellungscode erstellen? Der alte wird sofort ungültig.';

  @override
  String get leaveCampaign => 'Kampagne auf diesem Gerät verlassen';

  @override
  String get leaveCampaignDmWarning =>
      'Mit deinem Wiederherstellungscode kannst du jederzeit zurück.';

  @override
  String get leaveCampaignConfirm => 'Kampagne wirklich verlassen?';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get save => 'Speichern';

  @override
  String get confirm => 'OK';

  @override
  String get removedFromCampaign => 'Du bist nicht mehr Teil dieser Kampagne.';

  @override
  String get notifySeenTitle => 'Neues Pokémon gesichtet!';

  @override
  String get notifyCaughtTitle => 'Pokémon gefangen!';

  @override
  String get fieldCry => 'Ruf';

  @override
  String get playCry => 'Ruf abspielen';

  @override
  String get cryLocked => 'Ruf noch unbekannt';

  @override
  String get cryModern => 'Modern';

  @override
  String get cryRetro => 'Retro';

  @override
  String get cryFailed => 'Ruf konnte nicht geladen werden.';

  @override
  String get broadcastCry => 'Für die Gruppe abspielen';

  @override
  String get broadcastSent => 'Der Ruf erklingt bei der Gruppe.';

  @override
  String get heardCry => 'Ihr hört einen Ruf …';

  @override
  String get heardCryBody => 'Irgendwo in der Nähe ist ein Pokémon.';

  @override
  String get soundEffects => 'Pokédex-Töne';

  @override
  String get soundEffectsSubtitle =>
      'Beim Start und beim Ansehen eines Pokémon';

  @override
  String get offlineCries => 'Alle Rufe herunterladen';

  @override
  String get offlineCriesSize => 'ca. 17 MB';

  @override
  String get offlineImages => 'Alle Bilder herunterladen';

  @override
  String get offlineImagesSize => 'ca. 130 MB – am besten im WLAN';

  @override
  String offlineProgress(int done, int total) {
    return '$done / $total';
  }

  @override
  String get offlineDone => 'Fertig – alles offline verfügbar.';

  @override
  String get newCustomSpecies => 'Eigenes Pokémon';

  @override
  String get editCustomSpecies => 'Pokémon bearbeiten';

  @override
  String get delete => 'Löschen';

  @override
  String deleteCustomConfirm(String name) {
    return '„$name“ endgültig löschen? Auch die Freischaltung und deine Notizen dazu werden entfernt.';
  }

  @override
  String get imageTooLarge =>
      'Das Bild ist zu groß. Bitte ein kleineres wählen.';

  @override
  String get imageHint =>
      'Tippen, um ein Bild zu wählen. PNG mit transparentem Hintergrund ergibt die schönste Silhouette.';

  @override
  String get removeImage => 'Bild entfernen';

  @override
  String get pickAType => 'Bitte mindestens einen Typ wählen.';

  @override
  String get invalidNumber => 'Keine gültige Zahl';

  @override
  String get number => 'Nr.';

  @override
  String get genus => 'Kategorie';

  @override
  String get genusHint => 'z. B. Flammenkatzen-Pokémon';

  @override
  String get abilitiesHint => 'Mit Komma trennen';

  @override
  String get noCry => 'Kein Ruf';

  @override
  String cryRecipe(String bases, String pitch, String speed) {
    return 'Aus $bases · Tonhöhe $pitch · Tempo $speed';
  }

  @override
  String get rollCry => 'Würfeln';

  @override
  String get removeCry => 'Ohne Ruf';

  @override
  String get dmNotes => 'Notizen';

  @override
  String get dmNotesTitle => 'DM-Notizen (nur für dich)';

  @override
  String get dmNotesEmpty => 'Tippen, um Notizen und D&D-Werte zu ergänzen.';

  @override
  String get dndHp => 'TP';

  @override
  String get dndAc => 'RK';

  @override
  String get dndCr => 'HG';

  @override
  String get dndSpeed => 'Bewegung';

  @override
  String get dndAttacks => 'Angriffe / Aktionen';

  @override
  String get discardChanges => 'Ungespeicherte Änderungen verwerfen?';

  @override
  String get keepEditing => 'Weiter bearbeiten';

  @override
  String get discard => 'Verwerfen';

  @override
  String get navTeam => 'Team';

  @override
  String get navLog => 'Logbuch';

  @override
  String get teamEmpty => 'Noch keine Pokémon im Team.';

  @override
  String get hpMinus => '1 TP abziehen';

  @override
  String get hpPlus => '1 TP heilen';

  @override
  String get pickSpecies => 'Pokémon wählen';

  @override
  String get pickSpeciesMulti => 'Pokémon hinzufügen';

  @override
  String get owner => 'Trainer';

  @override
  String get nickname => 'Spitzname';

  @override
  String get maxHp => 'Max. TP';

  @override
  String get moves => 'Attacken';

  @override
  String get addEncounter => 'Begegnung eintragen';

  @override
  String get editEncounter => 'Begegnung bearbeiten';

  @override
  String get logEmpty =>
      'Noch keine Begegnungen. Euer DM trägt sie im Laufe des Abenteuers ein.';

  @override
  String get logEmptyDm =>
      'Noch keine Begegnungen. Trage ein, wem die Gruppe begegnet ist.';

  @override
  String get place => 'Ort';

  @override
  String get placeHint => 'z. B. Route 3, Vertania-Wald';

  @override
  String get outcome => 'Ausgang';

  @override
  String get outcomeSeen => 'Gesichtet';

  @override
  String get outcomeFought => 'Gekämpft';

  @override
  String get outcomeCaught => 'Gefangen';

  @override
  String get outcomeFled => 'Geflohen';

  @override
  String get outcomeBefriended => 'Angefreundet';

  @override
  String get revealFromEncounter => 'Neue Pokémon im Pokédex freischalten';

  @override
  String get audienceTitle => 'Wer sieht das?';

  @override
  String get audienceVisibleTo => 'Sichtbar für';

  @override
  String get audienceAll => 'Alle';

  @override
  String get audienceNobody => 'Niemand';

  @override
  String get audienceSome => 'Nur bestimmte Spieler';

  @override
  String get audienceSomeHint => 'Z. B. wenn sich die Gruppe getrennt hat';

  @override
  String get audienceNoPlayers => 'Noch keine Spieler beigetreten.';

  @override
  String get broadcastToAll => 'Für alle abspielen';

  @override
  String get broadcastToSome => 'Für bestimmte Spieler …';

  @override
  String get navMap => 'Karte';

  @override
  String get navMore => 'Mehr';

  @override
  String get edit => 'Bearbeiten';

  @override
  String get description => 'Beschreibung';

  @override
  String get mapNames => 'Namen anzeigen';

  @override
  String get mapEdit => 'Karte bearbeiten';

  @override
  String get mapEditHint =>
      'Tippe auf die Karte, um eine Stelle zu benennen. Namen lassen sich verschieben.';

  @override
  String get mapEmptyDm =>
      'Tippe auf den Stift, um Orte zu benennen, und auf die Stecknadel, um die Gruppe auf die Karte zu setzen.';

  @override
  String get mapNobodyHint =>
      'Ohne Auswahl bleibt es für alle Spieler unentdeckt.';

  @override
  String get mapMetHere => 'Begegnungen hier';

  @override
  String get mapYouAreHere => 'Ihr seid hier';

  @override
  String mapGroupHere(String names) {
    return 'Hier: $names';
  }

  @override
  String get mapRemoveParty => 'Gruppe von der Karte nehmen';

  @override
  String mapDeleteTitle(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get mapDeleteBody => 'Begegnungen an diesem Ort bleiben erhalten.';

  @override
  String get mapNewPlace => 'Neuer Ort';

  @override
  String get mapEditPlace => 'Ort bearbeiten';

  @override
  String get mapPlaceName => 'Name';

  @override
  String get mapFit => 'Ganze Karte';

  @override
  String get pickTrainerIcon => 'Dein Symbol auf der Karte';

  @override
  String get mapShowParty => 'Zur Gruppe';

  @override
  String get mapPlaceParty => 'Gruppe auf die Karte setzen';

  @override
  String get mapDragPin => 'Zieh die Nadel, um die Gruppe zu bewegen.';

  @override
  String get mapSplit => 'Spieler abspalten …';

  @override
  String get mapGather => 'Alle hier sammeln';

  @override
  String get logEncounters => 'Begegnungen';

  @override
  String get logQuests => 'Aufträge';

  @override
  String get questAdd => 'Auftrag eintragen';

  @override
  String get questNew => 'Neuer Eintrag';

  @override
  String get questEdit => 'Eintrag bearbeiten';

  @override
  String get questTitle => 'Titel';

  @override
  String get questKindQuest => 'Auftrag';

  @override
  String get questKindRumor => 'Gerücht';

  @override
  String get questOpen => 'Offen';

  @override
  String get questDone => 'Erledigt';

  @override
  String get questFailed => 'Gescheitert';

  @override
  String get questsOpen => 'Offene Aufträge';

  @override
  String get questsRumors => 'Gerüchte';

  @override
  String questsFinished(int count) {
    return 'Abgeschlossen ($count)';
  }

  @override
  String get questsEmpty => 'Noch keine Aufträge. Haltet die Ohren offen!';

  @override
  String get questsEmptyDm =>
      'Noch leer. Trag Aufträge und Gerüchte ein, die die Gruppe aufschnappt.';

  @override
  String get questDraft => 'Entwurf – noch für niemanden sichtbar';

  @override
  String questDeleteTitle(String title) {
    return '„$title“ löschen?';
  }

  @override
  String get notifyQuestTitle => 'Logbuch';

  @override
  String notifyNewQuest(String title) {
    return 'Neuer Auftrag: $title';
  }

  @override
  String notifyNewRumor(String title) {
    return 'Neues Gerücht: $title';
  }

  @override
  String notifyQuestDone(String title) {
    return 'Auftrag erledigt: $title';
  }

  @override
  String notifyQuestFailed(String title) {
    return 'Auftrag gescheitert: $title';
  }

  @override
  String get showJoinQr => 'QR-Code zeigen';

  @override
  String get joinQrHint =>
      'Neue Spieler scannen den Code auf dem Startbildschirm.';

  @override
  String get scanJoinQr => 'QR-Code scannen';

  @override
  String get scanHint => 'Halte die Kamera auf den QR-Code deines DMs.';

  @override
  String get scanWrongCode => 'Das ist kein Beitrittscode für diese App.';

  @override
  String get cameraDenied =>
      'Ohne Kamerazugriff kann nicht gescannt werden. Gib den Code einfach von Hand ein.';

  @override
  String get cameraError => 'Die Kamera konnte nicht gestartet werden.';

  @override
  String get close => 'Schließen';

  @override
  String get shinyShow => 'Shiny anzeigen';

  @override
  String get shinyHide => 'Normale Farben anzeigen';

  @override
  String get shiny => 'Shiny';

  @override
  String get shinyImage => 'Shiny-Bild';

  @override
  String get shinyImageAdd => 'Shiny-Bild wählen';

  @override
  String get shinyImageRemove => 'Shiny-Bild entfernen';

  @override
  String get offlineShinies => 'Alle Shiny-Bilder herunterladen';

  @override
  String get region => 'Region';

  @override
  String get allRegions => 'Alle Regionen';

  @override
  String get noRegion => 'Keine Region';

  @override
  String get regions => 'Regionen';

  @override
  String get regionsSubtitle => 'Eigene Regionen für Fakemon anlegen';

  @override
  String get manageRegions => 'Eigene Regionen verwalten';

  @override
  String get newRegion => 'Neue Region';

  @override
  String get regionName => 'Name der Region';

  @override
  String get noCustomRegions =>
      'Noch keine eigenen Regionen. Lege eine an und weise sie deinen eigenen Pokémon im Editor zu.';

  @override
  String deleteRegionConfirm(String name) {
    return '„$name“ löschen? Pokémon aus dieser Region bleiben erhalten, haben dann aber keine Region mehr.';
  }

  @override
  String regionPokemonCount(int count) {
    return '$count Pokémon';
  }

  @override
  String get items => 'Items';

  @override
  String get itemsSubtitle => 'Alle Items mit Wirkung und Preis';

  @override
  String get searchItems => 'Item suchen';

  @override
  String get movesSubtitle => 'Alle Attacken mit Schaden, Reichweite und AP';

  @override
  String get searchMoves => 'Attacke suchen';

  @override
  String get tms => 'TMs';

  @override
  String get tmsSubtitle => 'Alle TMs mit Preis und Attacke';

  @override
  String get allCategories => 'Alle';

  @override
  String get nothingFound => 'Nichts gefunden';

  @override
  String get notForSale => 'Unverkäuflich';

  @override
  String get add => 'Hinzufügen';

  @override
  String get sourceLearnable => 'Per Level';

  @override
  String get sourceTm => 'TMs';

  @override
  String get sourceEgg => 'Ei';

  @override
  String get sourceAll => 'Alle';

  @override
  String get moveTime => 'Zeit';

  @override
  String get movePower => 'Attackenkraft';

  @override
  String get moveRange => 'Reichweite';

  @override
  String get moveDuration => 'Dauer';

  @override
  String get movePp => 'AP';

  @override
  String get moveDamage => 'Schaden';

  @override
  String get moveHealing => 'Heilung';

  @override
  String get moveReduction => 'Verringerung';

  @override
  String get moveSave => 'Rettungswurf';

  @override
  String get moveAttack => 'Angriff';

  @override
  String get moveArea => 'Bereich';

  @override
  String get damageTiers => 'Würfel ab Level 1/5/10/17';

  @override
  String get higherLevels => 'Höhere Level';

  @override
  String get rulesInEnglish => 'D&D-Regeltext (Englisch)';

  @override
  String get values5e => 'D&D-5e-Werte';

  @override
  String get form => 'Form';

  @override
  String get size5e => 'Größe';

  @override
  String get hitDice => 'Trefferwürfel';

  @override
  String get minLevel => 'Mindestlevel';

  @override
  String get skills => 'Fertigkeiten';

  @override
  String get savingThrows => 'Rettungswürfe';

  @override
  String get senses => 'Sinne';

  @override
  String get eggGroups => 'Ei-Gruppen';

  @override
  String get hpShort => 'TP';

  @override
  String get srShort => 'SR';

  @override
  String get learnableMoves => 'Attacken per Level';

  @override
  String get eggMoves => 'Ei-Attacken';

  @override
  String get possibleTms => 'Mögliche TMs';

  @override
  String fromLevel(int level) {
    return 'Ab Level $level';
  }

  @override
  String get startMoves => 'Start-Attacken';

  @override
  String get bag => 'Beutel';

  @override
  String get bagEmpty => 'Der Beutel ist leer.';

  @override
  String bagCount(int count) {
    return '$count Items';
  }

  @override
  String get addItem => 'Item hinzufügen';

  @override
  String get addPokemon => 'Pokémon hinzufügen';

  @override
  String get noPlayers =>
      'Noch keine Spieler dabei. Lade sie mit dem Beitrittscode ein (Mehr → Kampagne).';

  @override
  String teamLoadFailed(String error) {
    return 'Team-Daten konnten nicht geladen werden: $error';
  }

  @override
  String get formerTrainer => 'Ehemaliger Trainer';

  @override
  String get transferAll => 'Alles übertragen an …';

  @override
  String levelLabel(int level) {
    return 'Level $level';
  }

  @override
  String get heldItem => 'Getragenes Item';

  @override
  String get noHeldItem => 'Kein Item';

  @override
  String get removeItem => 'Item entfernen';

  @override
  String knownMoves(int count) {
    return 'Attacken ($count)';
  }

  @override
  String get addMove => 'Attacke hinzufügen';

  @override
  String get noMoves => 'Noch keine Attacken gewählt.';

  @override
  String get removeMove => 'Attacke entfernen';

  @override
  String get manyMovesHint =>
      'Normalerweise kennt ein Pokémon höchstens vier Attacken.';

  @override
  String get release => 'Freilassen';

  @override
  String releaseConfirm(String name) {
    return '„$name“ wirklich freilassen? Das kann nicht rückgängig gemacht werden.';
  }

  @override
  String get pokemonGone => 'Dieses Pokémon ist nicht mehr im Team.';

  @override
  String get more => 'Mehr';

  @override
  String get less => 'Weniger';
}
