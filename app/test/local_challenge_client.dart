// Explicit integration test for the production Flutter gateway and local Edge.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:forest_sokoban/data/supabase_scores.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/data/challenge_repository.dart';
import 'package:forest_sokoban/viewmodels/challenge_view_model.dart';
import 'package:forest_sokoban/viewmodels/challenge_play_view_model.dart';
import 'package:forest_sokoban/domain/puzzle.dart';
import 'package:uuid/uuid.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('production gateway creates and joins a room and submits a verified trace through Edge', () async {
    expect(SupabaseScores.url, 'http://127.0.0.1:55321');
    HttpOverrides.global = null;
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final db = await SqliteCampaignRepository.open(path: inMemoryDatabasePath);
    addTearDown(db.close);
    final gateway = SupabaseScores();
    final a = (await gateway.challengeSession(allowGuest: true))!;
    final auth = Supabase.instance.client.auth;
    addTearDown(() => Supabase.instance.dispose());
    final refreshA = auth.currentSession!.refreshToken!;
    final room = await a.call('create_challenge', {
      'p_request_id': const Uuid().v4(),
      'p_level_id': 'L01',
      'p_level_version': 1,
    });
    await auth.signInAnonymously();
    final b = (await gateway.challengeSession())!;
    expect(b.owner, isNot(a.owner));
    await b.call('join_challenge', {'p_invite_code': room['invite_code']});
    final first = await b.submit({
      'room_id': room['room_id'],
      'submission_id': const Uuid().v4(),
      'actions': [
        {'type': 'move', 'direction': 'R'},
        {'type': 'move', 'direction': 'R'},
      ],
    });
    expect(first['verified_steps'], 2);
    await auth.setSession(refreshA);
    final restoredA = (await gateway.challengeSession())!;
    expect(restoredA.owner, a.owner);
    final repo = ChallengeRepository(db.database);
    final play = ChallengePlayViewModel(
      repo,
      restoredA,
      room['room_id'] as String,
      testLevels().first,
      automaticTimer: false,
    );
    addTearDown(play.dispose);
    await play.initialize();
    play.resume();
    await play.move(Direction.right);
    await play.move(Direction.right);
    await play.submit();
    expect(play.state, 'synced', reason: play.error);
    expect(play.receipt!['outcome'], 'draw');
    final hub = ChallengeViewModel(repo, gateway.challengeSession);
    addTearDown(hub.dispose);
    await hub.refresh();
    expect(hub.rooms.any((r) => r['room_id'] == room['room_id']), isTrue);
    expect(await db.database.query('progress'), isEmpty);
    expect(await db.database.query('campaign_save'), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
