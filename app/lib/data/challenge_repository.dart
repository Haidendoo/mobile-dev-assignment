import 'dart:convert';

import 'package:sqflite/sqflite.dart';

class ChallengeFailure implements Exception {
  const ChallengeFailure(this.code, {this.permanent = false});
  final String code;
  final bool permanent;
}

String challengeFailureMessage(String code) => switch (code) {
  'AUTH_REQUIRED' || 'SESSION_CHANGED' =>
    'Your online session changed. Return to the menu and try again.',
  'INVALID_INVITE_CODE' || 'ROOM_NOT_FOUND' =>
    'This room was not found. Check the invite code or open My Rooms.',
  'SELF_JOIN' => 'You created this room. Share its code with another player.',
  'ROOM_FULL' => 'Another player has already joined this room.',
  'ROOM_NOT_WAITING' =>
    'This room is no longer waiting. Refresh to see its current status.',
  'ROOM_EXPIRED' || 'SUBMISSION_TOO_LATE' =>
    'The room deadline has passed. Start a new challenge to play again.',
  'ROOM_NOT_ACTIVE' => 'This room is not active. Refresh its current status.',
  'ALREADY_SUBMITTED' => 'A result was already verified for this room.',
  'RATE_LIMITED' => 'Too many requests. Wait a minute before trying again.',
  'SERVER_ERROR' => 'The challenge service is unavailable. Please try again.',
  'IDEMPOTENCY_CONFLICT' => 'This request does not match the saved result. Reopen the room from My Rooms.',
  _ when RegExp(r'^[A-Z_]+$').hasMatch(code) => 'The challenge request could not be completed. Reopen the room and try again.',
  _ => code,
};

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
  Future<void> cacheRooms(String owner, List<Map<String, dynamic>> rooms) =>
      write('challenge/list/$owner', {'rooms': rooms});

  Future<void> cacheRoom(String owner, Map<String, dynamic> snapshot) async {
    await write(roomKey(owner, snapshot['room_id'] as String), snapshot);
    final list = await read('challenge/list/$owner');
    if (list == null) return;
    final rooms = (list['rooms'] as List).cast<Map<String, dynamic>>();
    final index = rooms.indexWhere(
      (room) => room['room_id'] == snapshot['room_id'],
    );
    final summary = {
      if (index >= 0) ...rooms[index],
      for (final entry in snapshot.entries)
        if (!const {
          'participants',
          'invite_code',
          'server_time',
        }.contains(entry.key))
          entry.key: entry.value,
    };
    if (index >= 0) {
      rooms[index] = summary;
    } else {
      rooms.insert(0, summary);
    }
    await cacheRooms(owner, rooms);
  }

  Future<List<Map<String, dynamic>>> cachedRooms(String owner) async {
    final list = await read('challenge/list/$owner');
    if (list != null) {
      return (list['rooms'] as List).cast<Map<String, dynamic>>();
    }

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
