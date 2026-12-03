import 'dart:async';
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
  Completer<void>? writeGate;
  @override
  Future<void> write(String key, Map<String, dynamic> value) async {
    if (writeGate != null) await writeGate!.future;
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

  for (final pause in [false, true]) {
    test('Challenge checkpoint retains a move unless paused: $pause', () async {
      final vm = ChallengePlayViewModel(
        store,
        ChallengeSession('A', (_, _) async => {}, (_) async => {}, () => true),
        'room',
        testLevels().first,
        automaticTimer: false,
      );
      addTearDown(vm.dispose);
      await vm.initialize();
      vm.resume();
      store.writeGate = Completer<void>();
      final checkpoint = vm.checkpoint();
      expect(vm.inputBusy, isFalse);
      final moving = vm.move(Direction.right);
      final pausing = pause ? vm.pause() : Future<void>.value();
      store.writeGate!.complete();
      await Future.wait([checkpoint, moving, pausing]);
      expect(vm.attempt!.steps, pause ? 0 : 1);
      expect(vm.actions, hasLength(pause ? 0 : 1));
    });
  }

  test(
    'an unfinished attempt becomes read-only when the room has expired',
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
      await vm.initialize();
      vm.resume();
      await vm.move(Direction.up);
      final attemptId = vm.attempt!.id;
      vm.dispose();
      await store.cacheRoom('A', {
        'room_id': 'room',
        'status': 'expired',
        'outcome': 'no_winner',
      });
      final reopened = ChallengePlayViewModel(
        store,
        session,
        'room',
        testLevels().first,
        automaticTimer: false,
      );
      addTearDown(reopened.dispose);
      await reopened.initialize();
      reopened.resume();
      expect(reopened.paused, isTrue);
      await reopened.move(Direction.down);
      await reopened.restart();
      expect(reopened.attempt!.id, attemptId);
      expect(reopened.attempt!.steps, 1);
      expect(reopened.actions, hasLength(1));
    },
  );

  test(
    'room outcome refresh preserves the receipt and survives offline reopening',
    () async {
      var offline = false;
      final session = ChallengeSession(
        'A',
        (_, _) async {
          if (offline) throw const SocketException('offline');
          return {
            'room_id': 'room',
            'level_id': 'L01',
            'level_version': 1,
            'status': 'completed',
            'outcome': 'draw',
            'participants': [],
          };
        },
        (payload) async => {
          'submission_id': payload['submission_id'],
          'status': 'accepted',
          'verified_steps': 2,
          'outcome': 'pending',
        },
        () => true,
      );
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
      await vm.move(Direction.right);
      await vm.submit();
      final receipt = Map<String, dynamic>.of(vm.receipt!);
      expect(vm.outcome, 'pending');
      await vm.refreshOutcome();
      expect(vm.outcome, 'draw');
      expect(vm.receipt, receipt);
      expect(vm.state, 'synced');
      offline = true;
      await vm.refreshOutcome();
      expect(vm.outcome, 'draw');
      expect(vm.outcomeStale, isTrue);
      expect(vm.error, contains('verified result is kept'));
      vm.dispose();
      final reopened = ChallengePlayViewModel(
        store,
        session,
        'room',
        testLevels().first,
        automaticTimer: false,
      );
      addTearDown(reopened.dispose);
      await reopened.initialize();
      expect(reopened.outcome, 'draw');
      expect(reopened.receipt, receipt);
      expect(reopened.solved, isTrue);
    },
  );

  test('outcome refresh ignores a response after the owner changes', () async {
    var current = true;
    final response = Completer<Map<String, dynamic>>();
    final started = Completer<void>();
    final session = ChallengeSession(
      'A',
      (_, _) {
        started.complete();
        return response.future;
      },
      (payload) async => {
        'submission_id': payload['submission_id'],
        'status': 'accepted',
        'verified_steps': 2,
        'outcome': 'pending',
      },
      () => current,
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
    vm.resume();
    await vm.move(Direction.right);
    await vm.move(Direction.right);
    await vm.submit();
    final pending = vm.refreshOutcome();
    await started.future;
    current = false;
    response.complete({
      'room_id': 'room',
      'level_id': 'L01',
      'level_version': 1,
      'outcome': 'draw',
    });
    await pending;
    expect(vm.outcome, 'pending');
    expect(await store.read(store.roomKey('A', 'room')), isNull);
    expect(vm.state, 'synced');
  });

  test('room list survives offline reopening with loaded pages and owner isolation', () async {
    var offline = false;
    final session = ChallengeSession(
      'A',
      (name, payload) async {
        if (offline) throw const SocketException('offline');
        return {
          'rooms': [
            {
              'room_id': payload['p_cursor'] == null ? 'first' : 'second',
              'status': 'active',
            },
          ],
          'next_cursor': payload['p_cursor'] == null ? 'page-two' : null,
        };
      },
      (_) async => {},
      () => true,
    );
    Future<ChallengeSession?> open({required bool allowGuest}) async => session;
    final vm = ChallengeViewModel(store, open);
    await vm.refresh();
    await vm.refresh(more: true);
    expect(vm.rooms.map((r) => r['room_id']), ['first', 'second']);
    vm.dispose();
    offline = true;
    final reopened = ChallengeViewModel(store, open);
    addTearDown(reopened.dispose);
    await reopened.refresh();
    expect(reopened.rooms.map((r) => r['room_id']), ['first', 'second']);
    expect(reopened.stale, isTrue);
    expect(reopened.nextCursor, isNull);
    expect(await store.cachedRooms('B'), isEmpty);
    // Summaries are not full room snapshots and must never overwrite them.
    expect(await store.read(store.roomKey('A', 'first')), isNull);
  });

  test(
    'late session initialization cannot repopulate a cleared account',
    () async {
      final gate = Completer<ChallengeSession?>();
      final vm = ChallengeViewModel(
        store,
        ({required allowGuest}) => gate.future,
      );
      addTearDown(vm.dispose);
      final pending = vm.refresh();
      vm.accountChanged();
      gate.complete(
        ChallengeSession(
          'A',
          (_, _) async => {
            'rooms': [
              {'room_id': 'private-A'},
            ],
            'next_cursor': null,
          },
          (_) async => {},
          () => true,
        ),
      );
      await pending;
      expect(vm.owner, isNull);
      expect(vm.rooms, isEmpty);
      expect(vm.error, isNull);
      expect(vm.busy, isFalse);
    },
  );

  test(
    'old create response cannot select a room or clear a newer busy operation',
    () async {
      final oldAck = Completer<Map<String, dynamic>>();
      final newAck = Completer<Map<String, dynamic>>();
      final oldStarted = Completer<void>();
      final newStarted = Completer<void>();
      var owner = 'A';
      Future<ChallengeSession?> open({required bool allowGuest}) async {
        final captured = owner;
        return ChallengeSession(
          captured,
          (name, _) async {
            if (name == 'create_challenge') {
              if (captured == 'A') {
                oldStarted.complete();
                return oldAck.future;
              }
              newStarted.complete();
              return newAck.future;
            }
            return {
              'room_id': 'room-B',
              'status': 'waiting',
              'participants': [],
            };
          },
          (_) async => {},
          () => true,
        );
      }

      final vm = ChallengeViewModel(store, open);
      addTearDown(vm.dispose);
      final first = vm.create(testLevels().first);
      await oldStarted.future;
      vm.accountChanged();
      owner = 'B';
      final second = vm.create(testLevels().first);
      await newStarted.future;
      oldAck.complete({'room_id': 'room-A'});
      expect(await first, isFalse);
      expect(vm.busy, isTrue);
      expect(vm.room, isNull);
      expect(vm.error, isNull);
      newAck.complete({'room_id': 'room-B'});
      expect(await second, isTrue);
      expect(vm.room!['room_id'], 'room-B');
      expect(vm.busy, isFalse);
      expect(await store.cachedRooms('A'), isEmpty);
    },
  );

  test('known backend failures give actionable player messages', () {
    expect(challengeFailureMessage('ROOM_FULL'), contains('already joined'));
    expect(challengeFailureMessage('RATE_LIMITED'), contains('Wait a minute'));
    expect(
      challengeFailureMessage('SUBMISSION_TOO_LATE'),
      contains('deadline'),
    );
  });

  test('opening a room updates its list summary without dropping other cached pages', () async {
    await store.cacheRooms('A', [
      {'room_id': 'first', 'status': 'waiting', 'created_at': '2026-12-01'},
      {'room_id': 'second', 'status': 'active'},
    ]);
    await store.cacheRoom('A', {
      'room_id': 'first',
      'status': 'completed',
      'participants': [],
      'outcome': 'draw',
    });
    final rooms = await store.cachedRooms('A');
    expect(rooms, hasLength(2));
    expect(rooms.first['status'], 'completed');
    expect(rooms.first['created_at'], '2026-12-01');
    expect(rooms.first.containsKey('participants'), isFalse);
    expect(
      (await store.read(store.roomKey('A', 'first')))!['participants'],
      isEmpty,
    );
  });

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
