import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/data/leaderboard_repository.dart';
import 'package:forest_sokoban/viewmodels/leaderboard_view_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'pending or failed upload never prevents public rankings from loading',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final db = await SqliteCampaignRepository.open(
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final pending = Completer<void>();
      var fetched = 0;
      final vm = LeaderboardViewModel(
        LeaderboardRepository(db.database, (level, version) async {
          fetched++;
          return {
            'level_id': level,
            'level_version': version,
            'generated_at': '2026-12-02T00:00:00Z',
            'entries': [],
          };
        }),
        publicationGrace: Duration.zero,
      );
      addTearDown(vm.dispose);
      await vm.load('L01', 1, afterPublish: () => pending.future);
      expect(vm.status, 'No scores yet');
      expect(fetched, 1);
      // A late upload failure is consumed by the detached timeout listener.
      pending.completeError(const SocketException('offline'));
      await vm.load(
        'L02',
        1,
        afterPublish: () async => throw const SocketException('offline'),
      );
      expect(vm.board!.levelId, 'L02');
      expect(fetched, 2);
    },
  );

  test(
    'stalled ranking request returns to the version-specific cache',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final db = await SqliteCampaignRepository.open(
        path: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final repository = LeaderboardRepository(
        db.database,
        (level, version) async => {
          'level_id': level,
          'level_version': version,
          'generated_at': '2026-12-02T00:00:00Z',
          'entries': [],
        },
      );
      await repository.refresh('L06', 2);
      final vm = LeaderboardViewModel(
        LeaderboardRepository(
          db.database,
          (_, _) => Completer<Map<String, dynamic>>().future,
        ),
        requestDeadline: const Duration(milliseconds: 10),
      );
      addTearDown(vm.dispose);
      await vm.load('L06', 2);
      expect(vm.status, 'Unable to refresh');
      expect(vm.board!.levelId, 'L06');
      expect(vm.board!.version, 2);
    },
  );

  test(
    'refresh reads after queued writes and repairs a damaged cache',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final repo = await SqliteCampaignRepository.open(
        path: inMemoryDatabasePath,
      );
      addTearDown(repo.close);
      await repo.database.insert('metadata', {
        'key': 'ranking/L01/v1',
        'value': 'broken',
      });
      final gate = Completer<void>();
      var requested = false;
      final vm = LeaderboardViewModel(
        LeaderboardRepository(repo.database, (id, version) async {
          requested = true;
          return {
            'level_id': id,
            'level_version': version,
            'entries': [],
            'generated_at': '2026-11-18T10:00:00Z',
          };
        }),
      );
      addTearDown(vm.dispose);
      final refresh = vm.load('L01', 1, afterPublish: () => gate.future);
      await Future<void>.delayed(Duration.zero);
      expect(requested, isFalse);
      gate.complete();
      await refresh;
      expect(vm.status, 'No scores yet');
      expect((await vm.repository.cached('L01', 1))?.entries, isEmpty);
    },
  );
  test('a late result cannot replace the selected level and offline cache is version-specific', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final repo = await SqliteCampaignRepository.open(
      path: inMemoryDatabasePath,
    );
    addTearDown(repo.close);
    final slow = Completer<Map<String, dynamic>>();
    var offline = false;
    Map<String, dynamic> board(String id, int version) => {
      'level_id': id,
      'level_version': version,
      'generated_at': '2026-11-18T10:00:00Z',
      'entries': [
        {
          'rank': 1,
          'display_name': 'Guest-123456789A',
          'steps': 7,
          'elapsed_ms': 4512,
        },
      ],
    };
    final vm = LeaderboardViewModel(
      LeaderboardRepository(repo.database, (id, version) async {
        if (offline) throw const SocketException('network unavailable');
        if (id == 'L01') return slow.future;
        return board(id, version);
      }),
    );
    addTearDown(vm.dispose);
    final first = vm.load('L01', 1);
    await vm.load('L06', 2);
    slow.complete(board('L01', 1));
    await first;
    expect(vm.board?.levelId, 'L06');
    offline = true;
    await vm.load('L06', 2);
    expect(vm.status, 'Offline');
    expect(vm.board?.entries.single.steps, 7);
    await vm.load('L06', 3);
    expect(vm.board, isNull);
  });
  test('optional API failure preserves public ranking and clears previous private best', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final db = await SqliteCampaignRepository.open(path: inMemoryDatabasePath);
    addTearDown(db.close);
    final vm = LeaderboardViewModel(
      LeaderboardRepository(
        db.database,
        (level, version) async => {
          'level_id': level,
          'level_version': version,
          'generated_at': '2026-11-29T00:00:00Z',
          'entries': [],
        },
        stats: (level, _) async => {'players': 2, 'finishes': 4},
        personal: (level, _) async {
          if (level == 'L02') throw const SocketException('unavailable');
          return {
            'best': {'steps': 2, 'elapsed_ms': 300},
          };
        },
      ),
    );
    addTearDown(vm.dispose);
    await vm.load('L01', 1);
    expect(vm.personalBest, (steps: 2, elapsedMs: 300));
    await vm.load('L02', 1);
    expect(vm.board!.levelId, 'L02');
    expect(vm.activity, (players: 2, finishes: 4));
    expect(vm.personalUnavailable, isTrue);
    expect(vm.personalBest, isNull);
  });
}
