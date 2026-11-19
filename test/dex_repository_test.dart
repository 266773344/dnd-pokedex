import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/data/models/dex_entry.dart';
import 'package:pokedex/data/repositories/dex_repository.dart';

void main() {
  late FakeFirebaseFirestore db;
  late DexRepository repo;
  Future<DexEntry> read() async {
    final d = await db.doc('campaigns/c/dex/25').get();
    return DexEntry.fromJson(d.id, d.data()!);
  }

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = DexRepository(db);
  });

  test('changing the level keeps fields unlocked meanwhile', () async {
    await repo.setLevel('c', '25', DexLevel.seen);
    final stale = await read();
    await repo.setFields('c', '25', {RevealField.size});

    // The panel still holds the snapshot from before the chip was toggled.
    await repo.setLevel('c', '25', DexLevel.caught, current: stale);
    expect((await read()).level, DexLevel.caught);
    expect((await read()).fields, {RevealField.size});

    await repo.setLevel('c', '25', DexLevel.seen, current: await read());
    expect((await read()).fields, {RevealField.size});
  });

  test('a new entry starts without fields; null hides it', () async {
    await repo.setLevel('c', '25', DexLevel.caught);
    expect((await read()).fields, isEmpty);
    await repo.setLevel('c', '25', null, current: await read());
    expect((await db.doc('campaigns/c/dex/25').get()).exists, isFalse);
  });
}
