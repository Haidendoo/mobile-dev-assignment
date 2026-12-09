import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/data/challenge_repository.dart';
import 'package:forest_sokoban/data/daily_repository.dart';
import 'package:forest_sokoban/viewmodels/daily_view_model.dart';
import 'package:forest_sokoban/domain/puzzle.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  test('daily save traces restore independently and submit keeps same ID with day ranking', () async {
    final repo = await SqliteCampaignRepository.open(
      path: inMemoryDatabasePath,
    );
    addTearDown(repo.close);
    await repo.database.insert('progress', {
      'level_key': 'L10/v2',
      'steps': 20,
      'elapsed_ms': 15000,
    });
    final store = ChallengeRepository(repo.database);
    var offline = false;
    final submissions = <Map<String, dynamic>>[];
    final data = {
      'day': '2026-12-09',
      'server_day': '2026-12-09',
      'map': ['#######', '#     #', r'# @$ .#', '#     #', '#######'],
      'leaderboard': {'entries': <Map<String, dynamic>>[]},
    };
    final session = ChallengeSession(
      'A',
      (operation, payload) async {
        if (offline) throw Exception('offline');
        return data;
      },
      (payload) async {
        submissions.add(Map.of(payload));
        return {
          'submission_id': payload['submission_id'],
          'status': submissions.length == 1 ? 'accepted' : 'duplicate',
          'verified_steps': 2,
        };
      },
      () => true,
    );
    DailyViewModel model() =>
        DailyViewModel(DailyRepository(store, () async => session));
    final first = model();
    await first.load();
    first.resume();
    await first.change(Direction.right);
    await first.pause();
    first.dispose();
    final restored = model();
    addTearDown(restored.dispose);
    offline = true;
    await restored.load();
    expect(restored.cached, isTrue);
    expect(restored.attempt!.steps, 1);
    expect(restored.paused, isTrue);
    restored.resume();
    await restored.change(Direction.right);
    expect(restored.solved, isTrue);
    offline = false;
    await restored.submit();
    await restored.submit();
    expect(submissions, hasLength(2));
    expect(submissions.first, submissions.last);
    expect(submissions.first['day'], '2026-12-09');
    expect(restored.status, contains('Published'));
    expect((await repo.loadProgress()).keys, ['L10/v2']);
    expect(await repo.loadSave(), isNull);
    expect(await repo.database.query('score_outbox'), isEmpty);
    final other = DailyViewModel(
      DailyRepository(
        store,
        () async =>
            ChallengeSession('B', session.call, session.submit, () => true),
      ),
    );
    addTearDown(other.dispose);
    await other.load();
    expect(other.attempt!.steps, 0);
  });
  test(
    'solved daily restored before direct Retry retains exact active time',
    () async {
      final repo = await SqliteCampaignRepository.open(
        path: inMemoryDatabasePath,
      );
      addTearDown(repo.close);
      final store = ChallengeRepository(repo.database);
      final sent = <Map<String, dynamic>>[];
      final session = ChallengeSession(
        'A',
        (_, _) async => {
          'day': '2026-12-09',
          'server_day': '2026-12-09',
          'map': ['#######', '#     #', r'# @$ .#', '#     #', '#######'],
          'leaderboard': {'entries': <Map<String, dynamic>>[]},
        },
        (payload) async {
          sent.add(Map.of(payload));
          return {
            'submission_id': payload['submission_id'],
            'status': 'accepted',
            'verified_steps': 2,
          };
        },
        () => true,
      );
      DailyViewModel model() =>
          DailyViewModel(DailyRepository(store, () async => session));
      final first = model();
      await first.load();
      first.resume();
      await first.change(Direction.right);
      await first.change(Direction.right);
      final saved = (await store.read(first.key))!;
      saved['elapsed_ms'] = 85432;
      await store.write(first.key, saved);
      first.dispose();
      final restored = model();
      addTearDown(restored.dispose);
      await restored.load();
      expect(restored.solved, isTrue);
      expect(restored.elapsedMs, 85432);
      expect(restored.attempt!.elapsedMs, 85432);
      await restored.submit();
      await restored.submit();
      expect(sent, hasLength(2));
      expect(sent.first['elapsed_ms'], 85432);
      expect(sent.first, sent.last);
      expect((await store.read(restored.key))!['elapsed_ms'], 85432);
    },
  );
}
