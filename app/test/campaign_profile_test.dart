import 'dart:convert';

import 'package:forest_sokoban/viewmodels/campaign_view_model.dart';
import 'package:forest_sokoban/domain/puzzle.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/data/campaign_profile_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  Future<SqliteCampaignRepository> open() =>
      SqliteCampaignRepository.open(path: inMemoryDatabasePath);
  test('legacy save progress and story stay with restored identity across switch and logout', () async {
    final repo = await open();
    addTearDown(repo.close);
    final db = repo.database;
    final profiles = CampaignProfileStore(db);
    await db.insert('progress', {
      'level_key': 'L01/v1',
      'steps': 2,
      'elapsed_ms': 500,
    });
    await db.insert('campaign_save', {
      'slot': 1,
      'payload': jsonEncode({'legacy': 'saved'}),
    });
    await db.insert('metadata', {'key': 'story.v1', 'value': 'legacy-story'});
    await db.insert('score_outbox', {
      'submission_id': 'legacy',
      'attempt_id': 'legacy',
      'level_key': 'L01/v1',
      'steps': 2,
      'elapsed_ms': 500,
    });
    await profiles.activate('A');
    expect((await db.query('score_outbox')).single['owner_id'], 'A');
    await profiles.activate('B');
    expect(await repo.loadProgress(), isEmpty);
    expect(await repo.loadSave(), isNull);
    expect(
      await db.query('metadata', where: 'key = ?', whereArgs: ['story.v1']),
      isEmpty,
    );
    await db.insert('progress', {
      'level_key': 'L02/v1',
      'steps': 6,
      'elapsed_ms': 800,
    });
    await profiles.activate(null);
    expect(await repo.loadProgress(), isEmpty);
    await profiles.activate('A');
    expect((await repo.loadProgress()).keys, ['L01/v1']);
    expect((await repo.loadSave())!['legacy'], 'saved');
    expect(
      (await db.query(
        'metadata',
        where: 'key = ?',
        whereArgs: ['story.v1'],
      )).single['value'],
      'legacy-story',
    );
    await profiles.activate('B');
    expect((await repo.loadProgress()).keys, ['L02/v1']);
  });
  test('legacy owner evidence keeps original progress away from another signed-in account', () async {
    final repo = await open();
    addTearDown(repo.close);
    final db = repo.database;
    await db.insert('progress', {
      'level_key': 'L01/v1',
      'steps': 2,
      'elapsed_ms': 100,
    });
    await db.insert('score_outbox', {
      'submission_id': 'old',
      'attempt_id': 'old',
      'owner_id': 'A',
      'level_key': 'L01/v1',
      'steps': 2,
      'elapsed_ms': 100,
    });
    final profiles = CampaignProfileStore(db);
    await profiles.activate('B');
    expect(await repo.loadProgress(), isEmpty);
    await profiles.activate('A');
    expect((await repo.loadProgress()).length, 1);
  });
  test(
    'anonymous identity adopts device guest; unrelated email does not adopt it',
    () async {
      final repo = await open();
      addTearDown(repo.close);
      final db = repo.database;
      final profiles = CampaignProfileStore(db);
      await profiles.activate(null);
      await db.insert('progress', {
        'level_key': 'L01/v1',
        'steps': 2,
        'elapsed_ms': 1000,
      });
      await db.insert('score_outbox', {
        'submission_id': 'guest',
        'attempt_id': 'guest',
        'owner_id': 'device-guest',
        'level_key': 'L01/v1',
        'steps': 2,
        'elapsed_ms': 1000,
      });
      await profiles.activate('email-B');
      expect(await repo.loadProgress(), isEmpty);
      expect(
        (await db.query('score_outbox')).single['owner_id'],
        'device-guest',
      );
      await profiles.activate(null);
      expect((await repo.loadProgress()).length, 1);
      await profiles.activate('anonymous-A', adoptGuest: true);
      expect((await repo.loadProgress()).length, 1);
      expect(
        (await db.query('score_outbox')).single['owner_id'],
        'anonymous-A',
      );
      await profiles.activate(null);
      expect(await repo.loadProgress(), isEmpty);
    },
  );
  test('failed profile transition rolls back original projection and active identity', () async {
    final repo = await open();
    addTearDown(repo.close);
    final db = repo.database;
    final profiles = CampaignProfileStore(db);
    await profiles.activate('A');
    await db.insert('progress', {
      'level_key': 'L01/v1',
      'steps': 2,
      'elapsed_ms': 10,
    });
    await db.execute(
      "CREATE TRIGGER fail_snapshot BEFORE INSERT ON metadata WHEN NEW.key LIKE 'campaign.profile/%' BEGIN SELECT RAISE(ABORT,'disk failure'); END",
    );
    await expectLater(profiles.activate('B'), throwsA(anything));
    expect((await repo.loadProgress()).length, 1);
    expect(
      (await db.query(
        'metadata',
        where: 'key = ?',
        whereArgs: [CampaignProfileStore.activeKey],
      )).single['value'],
      'user:A',
    );
  });
  test(
    'first anonymous adoption preserves the completed live attempt and result',
    () async {
      final repo = await open();
      addTearDown(repo.close);
      await CampaignProfileStore(repo.database).activate(null);
      final vm = CampaignViewModel(repo, automaticTimer: false);
      addTearDown(vm.dispose);
      await vm.initialize();
      await vm.start(vm.levels.first);
      await vm.move(Direction.right);
      await vm.move(Direction.right);
      expect(vm.solved, isTrue);
      final completed = vm.attempt;
      await vm.switchProfile('first-online-guest', adoptGuest: true);
      expect(vm.solved, isTrue);
      expect(identical(vm.attempt, completed), isTrue);
      expect(vm.completed, contains('L01/v1'));
      expect(
        (await repo.database.query('score_outbox')).single['owner_id'],
        'first-online-guest',
      );
    },
  );
}
