// Explicit local integration test. Run with the defines in the backend guide.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/account_operation_store.dart';
import 'package:forest_sokoban/data/account_repository.dart';
import 'package:forest_sokoban/data/campaign_repository.dart';
import 'package:forest_sokoban/viewmodels/account_view_model.dart';
import 'package:forest_sokoban/data/score_publisher.dart';
import 'package:forest_sokoban/data/supabase_scores.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('production client links the guest and recovers its original score after switching accounts', () async {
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
    final submission = const Uuid().v4();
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
    final accounts = SupabaseScores();
    final operations = AccountOperationStore(repo.database);
    final email = 'profile-${const Uuid().v4()}@example.test';
    final profile = AccountViewModel(accounts, operations: operations);
    await profile.send(EmailMode.link, email);
    expect(profile.operation?.sourceId, owner);
    final linkCode = await _inboxCode(
      email,
      'Link your Forest Sokoban account',
    );
    final wrongCode = linkCode == '000000' ? '000001' : '000000';
    expect(await profile.verify(email, wrongCode), isFalse);
    expect((await accounts.account())?.id, owner);
    profile.dispose();

    final reopened = AccountViewModel(accounts, operations: operations);
    addTearDown(reopened.dispose);
    await reopened.restore();
    expect(reopened.operation?.sourceId, owner);
    expect(
      await reopened.verify(email, linkCode),
      isTrue,
      reason: reopened.error,
    );
    expect(reopened.current?.id, owner);
    expect(reopened.current?.guest, isFalse);
    expect(await operations.read(), isNull);

    await Supabase.instance.client.auth.signInAnonymously();
    final other = (await accounts.account())!.id;
    expect(other, isNot(owner));
    await repo.database.insert('score_outbox', {
      'submission_id': const Uuid().v4(),
      'attempt_id': 'another-owner',
      'level_key': 'L04/v1',
      'steps': 11,
      'elapsed_ms': 1234,
      'owner_id': other,
    });
    await reopened.send(EmailMode.signIn, email);
    expect((await accounts.account())?.id, other);
    final signInCode = await _inboxCode(email, 'Sign in to Forest Sokoban');
    expect(
      await reopened.verify(email, signInCode),
      isTrue,
      reason: reopened.error,
    );
    expect(reopened.current?.id, owner);
    final recovered = await accounts.openSession(allowGuest: false);
    final receipt = await recovered!.submit({
      'p_submission_id': submission,
      'p_level_id': 'L04',
      'p_level_version': 1,
      'p_steps': 12,
      'p_elapsed_ms': 3456,
    });
    expect(receipt['status'], 'duplicate');
    await ScorePublisher(repo.database, accounts.openSession).flush();
    expect(await publisher.stateFor('another-owner'), 'pending');
    await Supabase.instance.dispose();
  });
}

Future<String> _inboxCode(String email, String subject) async {
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 4);
  Future<Map<String, dynamic>> get(String path) async {
    final request = await http.getUrl(
      Uri.parse('http://127.0.0.1:55324/api/v1/$path'),
    );
    final response = await request.close().timeout(const Duration(seconds: 4));
    if (response.statusCode != 200) {
      throw StateError('Local mail inbox unavailable.');
    }
    return jsonDecode(await response.transform(utf8.decoder).join())
        as Map<String, dynamic>;
  }

  try {
    for (var attempt = 0; attempt < 20; attempt++) {
      final inbox = await get('messages');
      for (final mail in inbox['messages'] as List) {
        if (mail['Subject'] != subject ||
            !(mail['To'] as List).any((to) => to['Address'] == email)) {
          continue;
        }
        final message = await get('message/${mail['ID']}');
        final code = RegExp(r'<strong>([0-9]{6})</strong>')
            .firstMatch(message['HTML'] as String);
        if (code != null) return code.group(1)!;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    throw StateError('OTP email did not arrive in the local inbox.');
  } finally {
    http.close(force: true);
  }
}
