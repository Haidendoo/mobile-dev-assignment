import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/data/score_publisher.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late SqliteCampaignRepository repo;
  late ScorePublisher publisher;
  String owner = 'guest-a';
  var unavailable = true;
  var signIns = 0;
  final requests = <Map<String, dynamic>>[];
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    owner = 'guest-a';
    unavailable = true;
    signIns = 0;
    requests.clear();
    repo = await SqliteCampaignRepository.open(path: inMemoryDatabasePath);
    publisher = ScorePublisher(repo.database, ({required allowGuest}) async {
      signIns++;
      return ScoreSession(owner, (payload) async {
        requests.add(payload);
        if (unavailable) throw TimeoutException('offline');
        return {
          'submission_id': payload['p_submission_id'],
          'status': 'duplicate',
        };
      });
    });
  });
  tearDown(() => repo.close());
  Future<void> enqueue() => repo.database.insert('score_outbox', {
    'submission_id': 'fixed',
    'attempt_id': 'attempt',
    'level_key': 'L06/v2',
    'steps': 18,
    'elapsed_ms': 2000,
  });
  test('unexpected receipt stays pending while an explicit validation failure is terminal', () async {
    await enqueue();
    var reject = false;
    final invalid = ScorePublisher(
      repo.database,
      ({required allowGuest}) async => ScoreSession('guest-a', (_) async {
        if (reject) throw const ScoreRejected();
        return {'submission_id': 'other', 'status': 'accepted'};
      }),
    );
    await expectLater(invalid.flush(), throwsFormatException);
    expect(await invalid.stateFor('attempt'), 'pending');
    reject = true;
    await invalid.flush();
    expect(await invalid.stateFor('attempt'), 'rejected');
  });
  test(
    'background pause leaves the next score queued until foreground retry',
    () async {
      await enqueue();
      await repo.database.insert('score_outbox', {
        'submission_id': 'second',
        'attempt_id': 'second',
        'level_key': 'L06/v2',
        'steps': 14,
        'elapsed_ms': 1500,
      });
      final sent = <String>[];
      late final ScorePublisher guarded;
      guarded = ScorePublisher(
        repo.database,
        ({required allowGuest}) async => ScoreSession(owner, (payload) async {
          sent.add(payload['p_submission_id'] as String);
          guarded.foreground = false;
          return {'submission_id': sent.last, 'status': 'accepted'};
        }),
      );
      await guarded.flush();
      expect(sent, ['fixed']);
      expect(await guarded.stateFor('second'), 'pending');
      guarded.foreground = true;
      await guarded.flush();
      expect(sent, ['fixed', 'second']);
    },
  );
  test(
    'Retry during an old failing request gets a fresh pass without restart',
    () async {
      await enqueue();
      final started = Completer<void>();
      final failedRequest = Completer<void>();
      var sessions = 0;
      final recovering = ScorePublisher(repo.database, ({
        required allowGuest,
      }) async {
        sessions++;
        return ScoreSession(owner, (payload) async {
          requests.add(Map.of(payload));
          if (sessions == 1) {
            started.complete();
            await failedRequest.future;
          }
          return {
            'submission_id': payload['p_submission_id'],
            'status': 'accepted',
          };
        });
      });
      final first = recovering.flush();
      await started.future;
      final retry = recovering.flush();
      failedRequest.completeError(TimeoutException('old connection'));
      await Future.wait([first, retry]);
      expect(sessions, 2);
      expect(requests, hasLength(2));
      expect(requests.first, requests.last);
      expect(await recovering.stateFor('attempt'), 'synced');
      expect(
        (await repo.database.query('score_outbox')).single['owner_id'],
        owner,
      );
    },
  );

  test('startup with no pending score does not create an identity', () async {
    await publisher.flush();
    expect(signIns, 0);
  });
  test(
    'timeout retains owner and payload across retry and account switch',
    () async {
      await enqueue();
      await expectLater(publisher.flush(), throwsA(isA<TimeoutException>()));
      expect(
        (await repo.database.query('score_outbox')).single['owner_id'],
        'guest-a',
      );
      expect(await publisher.stateFor('attempt'), 'pending');
      owner = 'guest-b';
      unavailable = false;
      await publisher.flush();
      expect(requests, hasLength(1));
      owner = 'guest-a';
      await publisher.flush();
      expect(requests.last, requests.first);
      expect(requests.last, {
        'p_submission_id': 'fixed',
        'p_level_id': 'L06',
        'p_level_version': 2,
        'p_steps': 18,
        'p_elapsed_ms': 2000,
      });
      expect(await publisher.stateFor('attempt'), 'synced');
    },
  );
}
