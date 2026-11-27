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
      'Unofficial, non-commercial fan app for tabletop role-playing groups of friends. Not affiliated with or endorsed by Nintendo, Creatures Inc., GAME FREAK inc. or The Pokémon Company. Pokémon and all related names and images are the property of their respective owners. Data from PokeAPI.';

  @override
  String get aboutDiscord => 'Questions or feedback? Message me on Discord';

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

  @override
  String get dmBadge => 'DM';

  @override
  String dexProgress(int discovered, int caught) {
    return '$discovered discovered · $caught caught';
  }

  @override
  String get statusFilter => 'Filter by status';

  @override
  String get statusAll => 'All';

  @override
  String get statusSeen => 'Seen';

  @override
  String get statusCaught => 'Caught';

  @override
  String get statusHidden => 'Hidden';

  @override
  String get nothingDiscovered =>
      'No Pokémon discovered yet.\nYour DM will unlock them during your adventure.';

  @override
  String get notDiscoveredYet => 'You haven\'t discovered this Pokémon yet.';

  @override
  String get unknownEntry => 'Little is known about this Pokémon so far …';

  @override
  String get hiddenFromPlayers => 'Still hidden from players';

  @override
  String get revealTitle => 'Reveal to the party';

  @override
  String get revealFieldsHint => 'Additionally unlocked details:';

  @override
  String get fieldArtwork => 'Image';

  @override
  String get fieldFlavor => 'Description';

  @override
  String get fieldSize => 'Height & weight';

  @override
  String get fieldGender => 'Gender';

  @override
  String get fieldAbilities => 'Abilities';

  @override
  String get fieldStats => 'Base stats';

  @override
  String saveFailed(String error) {
    return 'Saving failed: $error';
  }

  @override
  String get welcomeTitle => 'Welcome, adventurer!';

  @override
  String get welcomeText =>
      'Join your group\'s campaign or start a new one as DM.';

  @override
  String get modeJoin => 'Join';

  @override
  String get modeCreate => 'New campaign';

  @override
  String get yourCharacterName => 'Your name / character name';

  @override
  String get yourDmName => 'Your name';

  @override
  String get yourName => 'Name';

  @override
  String get campaignName => 'Campaign name';

  @override
  String get joinCode => 'Join code';

  @override
  String get joinCodeHelp => 'Ask your DM for it';

  @override
  String get recoveryCode => 'Recovery code';

  @override
  String get recoveryCodeHelp => 'You received it when creating the campaign';

  @override
  String get required => 'Required';

  @override
  String get joinAction => 'Join';

  @override
  String get createAction => 'Create campaign';

  @override
  String get recoverAction => 'Recover DM access';

  @override
  String get recoverLink => 'I\'m the DM and have a recovery code';

  @override
  String get backToCreate => 'Back';

  @override
  String get errorJoinCode => 'This join code doesn\'t exist (anymore).';

  @override
  String get errorRecoveryCode => 'The recovery code is invalid.';

  @override
  String get errorOffline => 'No connection. Please check your internet.';

  @override
  String errorGeneric(String error) {
    return 'Something went wrong: $error';
  }

  @override
  String get recoveryDialogTitle => 'Recovery code';

  @override
  String get recoveryDialogText =>
      'Store this code somewhere safe and don\'t share it. It gives you your DM rights back if you reinstall the app or switch phones.';

  @override
  String get recoveryDialogDone => 'Saved it';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get campaign => 'Campaign';

  @override
  String get youAreDm => 'You are the DM of this campaign';

  @override
  String get youArePlayer => 'You are a player in this campaign';

  @override
  String get rename => 'Rename';

  @override
  String partyMembers(int count) {
    return 'Party ($count)';
  }

  @override
  String get you => 'You';

  @override
  String get removeMember => 'Remove from campaign';

  @override
  String removeMemberConfirm(String name) {
    return 'Remove $name from the campaign? You may want to create a new join code afterwards.';
  }

  @override
  String get newJoinCode => 'New join code';

  @override
  String get newJoinCodeConfirm =>
      'Create a new join code? The old one stops working; existing members stay.';

  @override
  String get recoveryCodeInfo =>
      'Tap to create a new code (the old one becomes invalid)';

  @override
  String get newRecoveryCodeConfirm =>
      'Create a new recovery code? The old one stops working immediately.';

  @override
  String get leaveCampaign => 'Leave campaign on this device';

  @override
  String get leaveCampaignDmWarning =>
      'You can come back any time with your recovery code.';

  @override
  String get leaveCampaignConfirm => 'Really leave the campaign?';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get confirm => 'OK';

  @override
  String get removedFromCampaign => 'You are no longer part of this campaign.';

  @override
  String get notifySeenTitle => 'New Pokémon spotted!';

  @override
  String get notifyCaughtTitle => 'Pokémon caught!';

  @override
  String get fieldCry => 'Cry';

  @override
  String get playCry => 'Play cry';

  @override
  String get cryLocked => 'Cry still unknown';

  @override
  String get cryModern => 'Modern';

  @override
  String get cryRetro => 'Retro';

  @override
  String get cryFailed => 'Couldn\'t load the cry.';

  @override
  String get broadcastCry => 'Play for the party';

  @override
  String get broadcastSent => 'The cry sounds for the party.';

  @override
  String get heardCry => 'You hear a cry …';

  @override
  String get heardCryBody => 'A Pokémon is somewhere nearby.';

  @override
  String get soundEffects => 'Pokédex sounds';

  @override
  String get soundEffectsSubtitle => 'On launch and when viewing a Pokémon';

  @override
  String get offlineCries => 'Download all cries';

  @override
  String get offlineCriesSize => 'approx. 17 MB';

  @override
  String get offlineImages => 'Download all images';

  @override
  String get offlineImagesSize => 'approx. 130 MB – best on Wi-Fi';

  @override
  String offlineProgress(int done, int total) {
    return '$done / $total';
  }

  @override
  String get offlineDone => 'Done – everything is available offline.';

  @override
  String get newCustomSpecies => 'Custom Pokémon';

  @override
  String get editCustomSpecies => 'Edit Pokémon';

  @override
  String get delete => 'Delete';

  @override
  String deleteCustomConfirm(String name) {
    return 'Delete “$name” for good? Its reveal and your notes are removed too.';
  }

  @override
  String get imageTooLarge =>
      'The image is too large. Please pick a smaller one.';

  @override
  String get imageHint =>
      'Tap to pick an image. A PNG with a transparent background makes the best silhouette.';

  @override
  String get removeImage => 'Remove image';

  @override
  String get pickAType => 'Please pick at least one type.';

  @override
  String get invalidNumber => 'Not a valid number';

  @override
  String get number => 'No.';

  @override
  String get genus => 'Category';

  @override
  String get genusHint => 'e.g. Flame Cat Pokémon';

  @override
  String get abilitiesHint => 'Separate with commas';

  @override
  String get noCry => 'No cry';

  @override
  String cryRecipe(String bases, String pitch, String speed) {
    return 'From $bases · pitch $pitch · speed $speed';
  }

  @override
  String get rollCry => 'Roll';

  @override
  String get removeCry => 'No cry';

  @override
  String get dmNotes => 'Notes';

  @override
  String get dmNotesTitle => 'DM notes (only for you)';

  @override
  String get dmNotesEmpty => 'Tap to add notes and D&D stats.';

  @override
  String get dndHp => 'HP';

  @override
  String get dndAc => 'AC';

  @override
  String get dndCr => 'CR';

  @override
  String get dndSpeed => 'Speed';

  @override
  String get dndAttacks => 'Attacks / actions';

  @override
  String get discardChanges => 'Discard unsaved changes?';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get discard => 'Discard';

  @override
  String get navTeam => 'Team';

  @override
  String get navLog => 'Log';

  @override
  String get yourTeam => 'Your team';

  @override
  String get formerMember => 'Former member';

  @override
  String get addTeamMon => 'Add Pokémon';

  @override
  String get editTeamMon => 'Edit Pokémon';

  @override
  String get noPlayersYet => 'No players in this campaign yet.';

  @override
  String get teamEmpty => 'No Pokémon in this team yet.';

  @override
  String levelShort(int level) {
    return 'Lv. $level';
  }

  @override
  String get hpMinus => 'Lose 1 HP';

  @override
  String get hpPlus => 'Heal 1 HP';

  @override
  String get pickSpecies => 'Pick a Pokémon';

  @override
  String get pickSpeciesMulti => 'Add Pokémon';

  @override
  String get owner => 'Trainer';

  @override
  String get nickname => 'Nickname';

  @override
  String get level => 'Level';

  @override
  String get maxHp => 'Max HP';

  @override
  String get moves => 'Moves';

  @override
  String get releaseTeamMon => 'Release';

  @override
  String get addEncounter => 'Log encounter';

  @override
  String get editEncounter => 'Edit encounter';

  @override
  String get logEmpty =>
      'No encounters yet. Your DM logs them during your adventure.';

  @override
  String get logEmptyDm => 'No encounters yet. Log what the party ran into.';

  @override
  String get place => 'Place';

  @override
  String get placeHint => 'e.g. Route 3, Viridian Forest';

  @override
  String get outcome => 'Outcome';

  @override
  String get outcomeSeen => 'Spotted';

  @override
  String get outcomeFought => 'Fought';

  @override
  String get outcomeCaught => 'Caught';

  @override
  String get outcomeFled => 'Fled';

  @override
  String get outcomeBefriended => 'Befriended';

  @override
  String get revealFromEncounter => 'Reveal new Pokémon in the Pokédex';

  @override
  String get audienceTitle => 'Who sees this?';

  @override
  String get audienceVisibleTo => 'Visible to';

  @override
  String get audienceAll => 'Everyone';

  @override
  String get audienceNobody => 'Nobody';

  @override
  String get audienceSome => 'Only some players';

  @override
  String get audienceSomeHint => 'E.g. when the party has split up';

  @override
  String get audienceNoPlayers => 'No players have joined yet.';

  @override
  String get broadcastToAll => 'Play for everyone';

  @override
  String get broadcastToSome => 'Play for some players …';

  @override
  String get navMap => 'Map';

  @override
  String get navMore => 'More';

  @override
  String get edit => 'Edit';

  @override
  String get description => 'Description';

  @override
  String get mapNames => 'Show names';

  @override
  String get mapEdit => 'Edit map';

  @override
  String get mapEditHint =>
      'Tap the map to name a spot. Drag a name to move it.';

  @override
  String get mapEmptyDm =>
      'Tap the pencil to name places, and the pin to put the party on the map.';

  @override
  String get mapNobodyHint =>
      'With nobody picked it stays undiscovered for all players.';

  @override
  String get mapMetHere => 'Encounters here';

  @override
  String get mapYouAreHere => 'You are here';

  @override
  String mapGroupHere(String names) {
    return 'Here: $names';
  }

  @override
  String get mapRemoveParty => 'Take party off the map';

  @override
  String mapDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get mapDeleteBody => 'Encounters logged here are kept.';

  @override
  String get mapNewPlace => 'New place';

  @override
  String get mapEditPlace => 'Edit place';

  @override
  String get mapPlaceName => 'Name';

  @override
  String get mapFit => 'Whole map';

  @override
  String get pickTrainerIcon => 'Your symbol on the map';

  @override
  String get mapShowParty => 'Go to party';

  @override
  String get mapPlaceParty => 'Put the party on the map';

  @override
  String get mapDragPin => 'Drag the pin to move the party.';

  @override
  String get mapSplit => 'Split off players …';

  @override
  String get mapGather => 'Gather everyone here';

  @override
  String get logEncounters => 'Encounters';

  @override
  String get logQuests => 'Quests';

  @override
  String get questAdd => 'Add quest';

  @override
  String get questNew => 'New entry';

  @override
  String get questEdit => 'Edit entry';

  @override
  String get questTitle => 'Title';

  @override
  String get questKindQuest => 'Quest';

  @override
  String get questKindRumor => 'Rumour';

  @override
  String get questOpen => 'Open';

  @override
  String get questDone => 'Done';

  @override
  String get questFailed => 'Failed';

  @override
  String get questsOpen => 'Open quests';

  @override
  String get questsRumors => 'Rumours';

  @override
  String questsFinished(int count) {
    return 'Finished ($count)';
  }

  @override
  String get questsEmpty => 'No quests yet. Keep your ears open!';

  @override
  String get questsEmptyDm =>
      'Still empty. Add the quests and rumours the party picks up.';

  @override
  String get questDraft => 'Draft – not visible to anyone yet';

  @override
  String questDeleteTitle(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get notifyQuestTitle => 'Log';

  @override
  String notifyNewQuest(String title) {
    return 'New quest: $title';
  }

  @override
  String notifyNewRumor(String title) {
    return 'New rumour: $title';
  }

  @override
  String notifyQuestDone(String title) {
    return 'Quest done: $title';
  }

  @override
  String notifyQuestFailed(String title) {
    return 'Quest failed: $title';
  }

  @override
  String get showJoinQr => 'Show QR code';

  @override
  String get joinQrHint => 'New players scan this on the welcome screen.';

  @override
  String get scanJoinQr => 'Scan QR code';

  @override
  String get scanHint => 'Point the camera at your DM\'s QR code.';

  @override
  String get scanWrongCode => 'That isn\'t a join code for this app.';

  @override
  String get cameraDenied =>
      'Scanning needs camera access. You can type the code in instead.';

  @override
  String get cameraError => 'The camera couldn\'t be started.';

  @override
  String get close => 'Close';
}
