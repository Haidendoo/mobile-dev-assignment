// Explicit local integration test. Run with the defines in the backend guide.
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/data/score_publisher.dart';
import 'package:forest_sokoban/data/supabase_scores.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'production client publishes a saved result and restores its guest session',
    () async {
      expect(SupabaseScores.url, 'http://127.0.0.1:55321');
      HttpOverrides.global = null;
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final repo = await SqliteCampaignRepository.open(
        path: inMemoryDatabasePath,
      );
      addTearDown(repo.close);
      final gateway = SupabaseScores();
      final publisher = ScorePublisher(repo.database, gateway.openSession);
      const submission = 'bb303d11-0ed6-4bc4-bddf-1c757b8db113';
      await repo.database.insert('score_outbox', {
        'submission_id': submission,
        'attempt_id': 'local-smoke',
        'level_key': 'L04/v1',
        'steps': 12,
        'elapsed_ms': 3456,
      });
      await publisher.flush();
      expect(await publisher.stateFor('local-smoke'), 'synced');
      final owner = Supabase.instance.client.auth.currentUser!.id;
      final board = await gateway.leaderboard('L04', 1);
      expect(
        board['entries'],
        contains(isA<Map>().having((row) => row['steps'], 'steps', 12)),
      );
      await Supabase.instance.dispose();
      final restored = await SupabaseScores().openSession(allowGuest: false);
      expect(restored?.owner, owner);
      await Supabase.instance.dispose();
    },
  );
}
