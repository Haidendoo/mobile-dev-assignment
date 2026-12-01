import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/challenge_repository.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/viewmodels/challenge_view_model.dart';
import 'package:forest_sokoban/viewmodels/challenge_play_view_model.dart';
import 'package:forest_sokoban/domain/puzzle.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support.dart';

class FailingChallengeStore extends ChallengeRepository {
  FailingChallengeStore(super.db);
  bool fail = false;
  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    if (fail) throw const FileSystemException('injected failure');
    await super.write(key, value);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SqliteCampaignRepository db;
  late FailingChallengeStore store;
  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = await SqliteCampaignRepository.open(path: inMemoryDatabasePath);
    store = FailingChallengeStore(db.database);
  });
  tearDown(() => db.close());

  test(
    'paused challenge checkpoints do not toggle controls or write storage',
    () async {
      final session = ChallengeSession(
        'A',
        (_, _) async => {},
        (_) async => {},
        () => true,
      );
      final vm = ChallengePlayViewModel(
        store,
        session,
        'room',
        testLevels().first,
        automaticTimer: false,
      );
      addTearDown(vm.dispose);
      await vm.initialize();
      var notifications = 0;
      vm.addListener(() => notifications++);
      store.fail = true;
      await vm.checkpoint();
      expect(notifications, 0);
      expect(vm.error, isNull);
      expect(vm.busy, isFalse);
    },
  );

  test('create retry keeps the UUID after a lost server ACK and isolates account caches', () async {
    var account = 'A';
    final ids = <String>[];
    var fail = true;
    Future<ChallengeSession?> open({required bool allowGuest}) async {
      final owner = account;
      return ChallengeSession(
        owner,
        (name, payload) async {
          if (name == 'create_challenge') {
            ids.add(payload['p_request_id'] as String);
            if (fail) {
              fail = false;
              throw const SocketException('lost ACK');
            }
            return {'room_id': 'room'};
          }
          if (name == 'list_my_challenges') {
            return {'rooms': [], 'next_cursor': null};
          }
          return {'room_id': 'room', 'status': 'waiting', 'participants': []};
        },
        (_) async => {},
        () => account == owner,
      );
    }

    final vm = ChallengeViewModel(store, open);
    addTearDown(vm.dispose);
    expect(await vm.create(testLevels().first), isFalse);
    expect(await vm.create(testLevels().first), isTrue);
    expect(ids[0], ids[1]);
    expect((await store.cachedRooms('A')), hasLength(1));
    account = 'B';
    await vm.refresh();
    expect(vm.room, isNull);
    expect(vm.rooms, isEmpty);
    expect(await store.cachedRooms('B'), isEmpty);
  });

  test('offline solved trace survives reopening and retries the identical submission', () async {
    var current = 'A';
    var offline = true;
    final payloads = <Map<String, dynamic>>[];
    final session = ChallengeSession('A', (_, _) async => {}, (payload) async {
      payloads.add(payload);
      if (offline) throw const SocketException('offline');
      return {
        'submission_id': payload['submission_id'],
        'status': 'accepted',
        'verified_steps': 4,
        'outcome': 'pending',
      };
    }, () => current == 'A');
    final vm = ChallengePlayViewModel(
      store,
      session,
      'room',
      testLevels().first,
      automaticTimer: false,
    );
    await vm.initialize();
    vm.resume();
    await vm.move(Direction.right);
    await vm.undo();
    await vm.move(Direction.right);
    await vm.move(Direction.right);
    expect(vm.state, 'pending');
    expect(vm.attempt!.steps, 4);
    await vm.submit();
    expect(vm.state, 'pending');
    vm.dispose();
    final restored = ChallengePlayViewModel(
      store,
      session,
      'room',
      testLevels().first,
      automaticTimer: false,
    );
    addTearDown(restored.dispose);
    await restored.initialize();
    expect(restored.solved, isTrue);
    offline = false;
    await restored.submit();
    expect(restored.state, 'synced');
    expect(payloads[0], payloads[1]);
    expect(await db.database.query('progress'), isEmpty);
    expect(await db.database.query('campaign_save'), isEmpty);
    expect(await db.database.query('score_outbox'), isEmpty);
    current = 'B';
    final other = ChallengePlayViewModel(
      store,
      ChallengeSession('B', (_, _) async => {}, (_) async => {}, () => true),
      'room',
      testLevels().first,
      automaticTimer: false,
    );
    addTearDown(other.dispose);
    await other.initialize();
    expect(other.actions, isEmpty);
    expect(other.state, 'playing');
  });

  test(
    'failed disk write retains acknowledged board and forces pause',
    () async {
      final session = ChallengeSession(
        'A',
        (_, _) async => {},
        (_) async => {},
        () => true,
      );
      final vm = ChallengePlayViewModel(
        store,
        session,
        'room',
        testLevels().first,
        automaticTimer: false,
      );
      addTearDown(vm.dispose);
      await vm.initialize();
      final previous = vm.attempt;
      vm.resume();
      store.fail = true;
      await vm.move(Direction.right);
      expect(vm.attempt, same(previous));
      expect(vm.actions, isEmpty);
      expect(vm.paused, isTrue);
      store.fail = false;
      vm.resume();
      await vm.move(Direction.right);
      expect(vm.attempt!.steps, 1);
    },
  );

  test('late result becomes rejected and account switch cannot publish old-owner trace', () async {
    var owner = 'A', calls = 0;
    final session = ChallengeSession('A', (_, _) async => {}, (_) async {
      calls++;
      throw const ChallengeFailure('SUBMISSION_TOO_LATE', permanent: true);
    }, () => owner == 'A');
    final vm = ChallengePlayViewModel(
      store,
      session,
      'room',
      testLevels().first,
      automaticTimer: false,
    );
    addTearDown(vm.dispose);
    await vm.initialize();
    vm.resume();
    await vm.move(Direction.right);
    await vm.move(Direction.right);
    owner = 'B';
    await vm.submit();
    expect(calls, 0);
    owner = 'A';
    await vm.submit();
    expect(vm.state, 'rejected');
    expect(
      (await store.read(store.attemptKey('A', 'room')))!['state'],
      'rejected',
    );
  });
}
