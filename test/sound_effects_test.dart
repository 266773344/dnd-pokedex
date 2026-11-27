import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/audio/sound_effects.dart';

import 'helpers.dart';

void main() {
  testWidgets('plays the open sound on launch and scans a viewed Pokémon', (
    tester,
  ) async {
    final sounds = FakeSoundEffects();
    await pumpApp(tester, soundEffects: sounds);
    expect(sounds.played, [SoundEffect.open]);

    await tester.tap(find.text('Bisasam'));
    await tester.pumpAndSettle();
    expect(sounds.played, [SoundEffect.open, SoundEffect.scan]);

    // Rebuilds of the same page don't scan again.
    await tester.pump();
    expect(sounds.played, hasLength(2));
  });
}
