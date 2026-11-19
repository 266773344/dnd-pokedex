import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/core/audio/cry_player.dart';
import 'package:pokedex/data/models/dex_entry.dart';
import 'package:pokedex/data/repositories/dex_repository.dart';

import 'helpers.dart';

const _base =
    'https://raw.githubusercontent.com/PokeAPI/cries/main/cries/pokemon';

void main() {
  test('cry URLs: modern for all, retro only for Gen 1–5', () async {
    final catalog = await loadCatalog();
    final pikachu = catalog.byKey('25')!;
    expect(pikachu.cryUrl, '$_base/latest/25.ogg');
    expect(pikachu.legacyCryUrl, '$_base/legacy/25.ogg');
    final gen9 = catalog.byKey('1000')!;
    expect(gen9.cryUrl, '$_base/latest/1000.ogg');
    expect(gen9.legacyCryUrl, isNull);
    expect(catalog.species.where((s) => s.legacyCry), hasLength(649));
  });

  test('the cry is unlocked by "caught" or individually', () {
    const seen = DexEntry(key: '25', level: DexLevel.seen);
    const seenWithCry = DexEntry(
      key: '25',
      level: DexLevel.seen,
      fields: {RevealField.cry},
    );
    const caught = DexEntry(key: '25', level: DexLevel.caught);
    expect(seen.reveals(RevealField.cry), isFalse);
    expect(seenWithCry.reveals(RevealField.cry), isTrue);
    expect(caught.reveals(RevealField.cry), isTrue);
  });

  group('shouldPlayBroadcast', () {
    const pika = CrySource(['$_base/latest/25.ogg']);
    const a = CryBroadcast(source: pika, nonce: '1');
    const b = CryBroadcast(source: pika, nonce: '2');

    test('plays new broadcasts for players', () {
      expect(
        shouldPlayBroadcast(a, b, initialLoad: false, isDm: false),
        isTrue,
      );
      expect(
        shouldPlayBroadcast(null, a, initialLoad: false, isDm: false),
        isTrue,
      );
    });

    test('skips the stale value on launch, repeats, and the DM', () {
      expect(
        shouldPlayBroadcast(null, a, initialLoad: true, isDm: false),
        isFalse,
      );
      expect(
        shouldPlayBroadcast(a, a, initialLoad: false, isDm: false),
        isFalse,
      );
      expect(
        shouldPlayBroadcast(a, b, initialLoad: false, isDm: true),
        isFalse,
      );
      expect(
        shouldPlayBroadcast(a, null, initialLoad: false, isDm: false),
        isFalse,
      );
    });
  });

  testWidgets('players play unlocked cries and can switch to retro', (
    tester,
  ) async {
    final player = FakeCryPlayer();
    await pumpApp(
      tester,
      isDm: false,
      cryPlayer: player,
      entries: {
        '25': const DexEntry(
          key: '25',
          level: DexLevel.seen,
          fields: {RevealField.cry},
        ),
      },
    );
    await tester.tap(find.text('Pikachu'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.volume_up));
    expect(player.played, [
      const CrySource(['$_base/latest/25.ogg']),
    ]);

    await tester.tap(find.text('Retro'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.volume_up));
    expect(player.played.last, const CrySource(['$_base/legacy/25.ogg']));
    expect(find.byIcon(Icons.campaign_outlined), findsNothing);
  });

  testWidgets('a locked cry cannot be played', (tester) async {
    final player = FakeCryPlayer();
    await pumpApp(
      tester,
      isDm: false,
      cryPlayer: player,
      entries: {'25': const DexEntry(key: '25', level: DexLevel.seen)},
    );
    await tester.tap(find.text('Pikachu'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.volume_up), findsNothing);
    await tester.tap(find.byIcon(Icons.lock_outline));
    expect(player.played, isEmpty);
  });

  testWidgets('the DM always hears cries and can broadcast', (tester) async {
    final player = FakeCryPlayer();
    await pumpApp(tester, cryPlayer: player);
    await tester.tap(find.text('Bisasam'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.campaign_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.volume_up));
    expect(player.played.single.urls.single, '$_base/latest/1.ogg');
  });
}
