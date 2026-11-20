import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/core/session_watcher.dart';
import 'package:pokedex/data/models/campaign.dart';
import 'package:pokedex/data/models/quest.dart';
import 'package:pokedex/data/repositories/campaign_repository.dart';
import 'package:pokedex/data/repositories/quest_repository.dart';

import 'helpers.dart';

const _members = [
  Member(uid: 'dm', displayName: 'Oak'),
  Member(uid: 'player', displayName: 'Ash', joinCode: 'ABC234'),
  Member(uid: 'p2', displayName: 'Misty', joinCode: 'ABC234'),
];

Future<List<Quest>> _load(FakeFirebaseFirestore db) =>
    QuestRepository(db).watchQuests('c1').first;

Future<void> _openQuests(WidgetTester tester) async {
  await tester.tap(find.text('Logbuch').last);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Aufträge'));
  await tester.pumpAndSettle();
}

void main() {
  group('quest news', () {
    const open = Quest(id: 'a', title: 'Evoli finden');
    const rumor = Quest(id: 'b', title: 'Ein Geist', kind: QuestKind.rumor);

    test('new and finished quests are news, edits are not', () {
      expect(questNews(const [], const [open]), [(open, QuestNews.added)]);
      expect(
        questNews(const [open], [open.copyWith(description: 'Im Wald')]),
        isEmpty,
      );
      final done = open.copyWith(status: QuestStatus.done);
      expect(questNews(const [open, rumor], [done, rumor]), [
        (done, QuestNews.done),
      ]);
      final failed = rumor.copyWith(status: QuestStatus.failed);
      expect(questNews(const [rumor], [failed]), [(failed, QuestNews.failed)]);
      // Reopening isn't news.
      expect(questNews([done], const [open]), isEmpty);
    });

    test('json round trip', () {
      final q = Quest.fromJson(
        'x',
        const Quest(
          id: '',
          title: ' Ein Geist ',
          kind: QuestKind.rumor,
          status: QuestStatus.failed,
          place: 'Turm',
          audience: [],
        ).toJson(),
      );
      expect(
        (q.title, q.kind, q.status, q.place),
        ('Ein Geist', QuestKind.rumor, QuestStatus.failed, 'Turm'),
      );
      expect(q.audience, isEmpty);
      expect(QuestKind.parse('nonsense'), QuestKind.quest);
    });
  });

  test('join QR codes', () {
    final link = CampaignRepository.joinLink('ABC234');
    expect(CampaignRepository.joinCodeFromScan(link), 'ABC234');
    expect(CampaignRepository.joinCodeFromScan(' abc-234 '), 'ABC234');
    expect(CampaignRepository.joinCodeFromScan('https://example.com'), isNull);
    expect(CampaignRepository.joinCodeFromScan('ABC23'), isNull);
  });

  test("the DM's old devices are found after a recovery", () {
    const members = [
      ..._members,
      Member(uid: 'old-dm-phone', displayName: 'Oak'),
    ];
    expect(formerDmMembers(members, 'dm').map((m) => m.uid), ['old-dm-phone']);
    expect(formerDmMembers(_members, 'dm'), isEmpty);
  });

  testWidgets('the DM writes a quest and finishes it', (tester) async {
    final db = FakeFirebaseFirestore();
    await pumpApp(tester, firestore: db, members: _members);
    await _openQuests(tester);
    expect(find.textContaining('Noch leer'), findsOneWidget);

    await tester.tap(find.text('Auftrag eintragen'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Titel'),
      'Das verlorene Evoli',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Ort'), 'Vertania');
    await tester.pump();
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    var quests = (await tester.runAsync(() => _load(db)))!;
    expect(quests.single.title, 'Das verlorene Evoli');
    expect(quests.single.status, QuestStatus.open);
    expect(find.text('Offene Aufträge'), findsOneWidget);

    await tester.tap(find.text('Das verlorene Evoli'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Erledigt'));
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();
    quests = (await tester.runAsync(() => _load(db)))!;
    expect(quests.single.status, QuestStatus.done);
    expect(find.text('Abgeschlossen (1)'), findsOneWidget);
  });

  testWidgets('players see only what is shared with them', (tester) async {
    final db = FakeFirebaseFirestore();
    await tester.runAsync(() async {
      final repo = QuestRepository(db);
      await repo.saveQuest('c1', const Quest(id: '', title: 'Für alle'));
      await repo.saveQuest(
        'c1',
        const Quest(id: '', title: 'Für Misty', audience: ['p2']),
      );
      await repo.saveQuest(
        'c1',
        const Quest(
          id: '',
          title: 'Gerücht',
          kind: QuestKind.rumor,
          audience: ['player'],
        ),
      );
      await repo.saveQuest(
        'c1',
        const Quest(id: '', title: 'Entwurf', audience: []),
      );
    });
    await pumpApp(tester, isDm: false, firestore: db, members: _members);
    await _openQuests(tester);
    expect(find.text('Für alle'), findsOneWidget);
    expect(find.text('Gerücht'), findsOneWidget);
    expect(find.text('Gerüchte'), findsOneWidget);
    expect(find.text('Für Misty'), findsNothing);
    expect(find.text('Entwurf'), findsNothing);
    expect(find.text('Auftrag eintragen'), findsNothing);
  });
}
