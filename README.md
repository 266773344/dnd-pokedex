# Tabletop Pokédex

Unofficial, non-commercial Flutter Android app for tabletop role-playing groups
of friends. The DM reveals Pokémon during the campaign; every player's phone
shows only what the party has discovered, synced live via Firebase.

- Android 7+ (minSdk 24, targetSdk 36), phone / tablet adaptive layouts
- German first, English fallback (switch in *Einstellungen*)
- Bundled catalog of all 1025 mainline species (PokeAPI data)

## How it works

- Everyone signs in anonymously. Whoever creates a campaign is its **DM** and
  gets a 6-character **join code** for the players and a private **recovery
  code** to reclaim the DM role on a new phone / after reinstalling.
- The DM opens any Pokémon and sets it to *Verborgen*, *Gesichtet* (silhouette,
  name, types) or *Gefangen* (everything). For "seen" Pokémon, single details
  (image, description, size, …) can be unlocked.
- Players get a snackbar / notification when something new is revealed.
- **Cries** (from PokeAPI, modern + retro for Gen 1–5) are a separately
  unlockable detail. The DM can play a cry on every player's phone ("Ihr hört
  einen Ruf …") without revealing the Pokémon (`campaigns/{cid}/live/cry`).
- The DM can create **custom Pokémon** (picture, types, size, gender, stats,
  abilities and a generated cry rolled from real ones) and keeps private
  **DM notes** with a D&D stat block per species. Players can only read a
  custom Pokémon once it has been revealed.
- **Shiny** artwork can be toggled on every Pokémon page; custom Pokémon can
  get their own shiny picture.
- The dex can be filtered by **region**. The DM can create regions for custom
  Pokémon (*Mehr → Regionen*).
- **Team**: every player has Pokémon (level, form, held item, moves from level,
  TM or egg, HP, notes) and a bag of items. Players edit their own, the DM everyone's.
- D&D 5e values, items, moves and TMs come from [poke5e.app](https://poke5e.app).
- Artwork and cries are cached on disk; Settings can pre-download all of them
  for offline play.
- The **region map** is the artwork in `assets/images/region.jpg`. The DM
  names spots on it (floating labels, hidden until revealed to some or all
  players) and drags the party's pin around; a split party gets one pin per
  group. Positions are stored as fractions of the image.
- The **Logbuch** tab has the encounter log and the **quest log**: quests and
  rumours the DM writes (open / done / failed), shared with everyone, some
  players, or nobody yet (draft). Players get a snackbar or notification when
  one is added or finished.
- Players can **join by QR code**: the DM shows it next to the join code
  (*Kampagne*), players scan it from the welcome screen.
- After a DM recovery, the DM's old device is removed from the party
  automatically.
- `firebase/firestore.rules` enforces all of this server-side.

## Develop

```sh
flutter pub get
flutter test
flutter run
```

### Against the local Firebase emulators

```sh
firebase emulators:start --only auth,firestore --project dnd-pokedex
flutter run --dart-define=USE_EMULATOR=true
```

`firebase/tests/e2e.js` plays "the other phone" against the running emulators
(`node e2e.js seed`, `node e2e.js reveal 25 1`, `node e2e.js dump`).

### Security-rules tests

```sh
cd firebase/tests && npm install && cd ../..
firebase emulators:exec --only firestore --project demo-pokedex "npm --prefix firebase/tests test"
```

The emulator needs Java; Android Studio's bundled JBR works
(`JAVA_HOME=C:\Program Files\Android\Android Studio\jbr`).

### Deploying rules

```sh
firebase deploy --only firestore --project dnd-pokedex
```

### Refresh the Pokémon catalog

```sh
dart run tool/fetch_pokeapi.dart   # writes assets/data/*.json
```

Responses are cached in `.dart_tool/pokeapi_cache`.

### Refresh the Pokémon 5e data

```sh
dart run tool/fetch_poke5e.dart    # items, moves, TMs, stat blocks
```

poke5e.app's rules texts are English. The German move descriptions are the
games' own (from PokeAPI). The German item texts are ours and live
in `tool/poke5e_items_de.json`; the script lists items that aren't translated.

### Build notes

- `android/gradle.properties` sets `kotlin.incremental=false`: project and pub
  cache live on different drives, which breaks Kotlin's incremental caches.
- `compileSdk = 37` is required by `flutter_local_notifications`; the app still
  targets API 36 and runs on API 24+.

## Status

| Milestone | State |
|---|---|
| 1. Scaffold, l10n, responsive shell | done |
| 2. Catalog + Pokédex UI, type chart | done |
| 3. Firebase: auth, create/join campaign, DM recovery, security rules | done |
| 4. Live reveal sync, staged reveal, admin controls, notifications | done |
| 4b. Cries (play, retro toggle, unlockable, DM broadcast), offline download | done |
| 5. Custom species editor, DM notes & D&D stats | done |
| 5b. Shinies, regions, 5e data, player teams and bags | done |
| 6. Player collections, encounter log, split-party visibility | done |
| 7. Region map (image, floating place names, party pins, fog of war) | done |
| 8. Quests & rumours, QR join, app icon, DM cleanup after recovery | done |

## Legal

Private fan project, not for public distribution. Pokémon and all related
names and artwork are © Nintendo, Creatures Inc. and GAME FREAK inc.
