import 'dart:convert';

import 'package:sqflite/sqflite.dart';

class ChallengeFailure implements Exception {
  const ChallengeFailure(this.code, {this.permanent = false});
  final String code;
  final bool permanent;
}

class ChallengeSession {
  ChallengeSession(this.owner, this.call, this.submit, this.isCurrent);
  final String owner;
  final Future<Map<String, dynamic>> Function(String, Map<String, dynamic>)
  call;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>) submit;
  final bool Function() isCurrent;
  void check() {
    if (!isCurrent()) throw const ChallengeFailure('SESSION_CHANGED');
  }
}

class ChallengeRepository {
  ChallengeRepository(this.db);
  final Database db;
  Future<Map<String, dynamic>?> read(String key) async {
    final rows = await db.query('metadata', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty
        ? null
        : Map<String, dynamic>.from(jsonDecode(rows.single['value'] as String));
  }

  Future<void> write(String key, Map<String, dynamic> value) async {
    await db.insert('metadata', {
      'key': key,
      'value': jsonEncode(value),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  String roomKey(String owner, String room) => 'challenge/room/$owner/$room';
  String attemptKey(String owner, String room) =>
      'challenge/attempt/$owner/$room';
  Future<List<Map<String, dynamic>>> cachedRooms(String owner) async {
    final rows = await db.query(
      'metadata',
      where: 'key LIKE ?',
      whereArgs: ['challenge/room/$owner/%'],
      orderBy: 'key',
    );
    return rows
        .map(
          (row) =>
              Map<String, dynamic>.from(jsonDecode(row['value'] as String)),
        )
        .toList();
  }
}
