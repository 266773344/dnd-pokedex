# D&D Pokédex

Private Flutter Android app for our D&D group. The DM reveals Pokémon during
the campaign; every player's phone shows only what the party has discovered.

- Android 7+ (minSdk 24, targetSdk 36), phone / tablet adaptive layouts
- German first, English fallback (switch in *Einstellungen*)
- Bundled catalog of all 1025 mainline species (PokeAPI data)

## Develop

```sh
flutter pub get
flutter test
flutter run
```

### Refresh the Pokémon catalog

```sh
dart run tool/fetch_pokeapi.dart   # writes assets/data/*.json
```

Responses are cached in `.dart_tool/pokeapi_cache`.

### Windows note

`android/gradle.properties` sets `kotlin.incremental=false` because the project
and the pub cache live on different drives, which breaks Kotlin's incremental
caches.

## Status

| Milestone | State |
|---|---|
| 1. Scaffold, l10n, responsive shell | done |
| 2. Catalog + Pokédex UI, type chart | done |
| 3. Firebase: auth, create/join campaign, security rules | next |
| 4. Live reveal sync, staged reveal, admin screens, notifications | |
| 5. Custom species editor, DM notes & D&D stats | |
| 6. Player collections, encounter log | |
| 7. Map (upload, pins, fog of war) | |
| 8. Quests, polish, release signing | |

## Legal

Private fan project, not for public distribution. Pokémon and all related
names and artwork are © Nintendo, Creatures Inc. and GAME FREAK inc.
