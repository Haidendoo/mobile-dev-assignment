import 'package:sqflite/sqflite.dart';

/// Each sender is pinned to the same identity as its credential.
class ScoreSession {
  ScoreSession(this.owner, this.submit);
  final String owner;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>) submit;
}

class ScoreRejected implements Exception {
  const ScoreRejected();
}

class ScorePublisher {
  ScorePublisher(this.database, this.openSession);
  final Database database;
  final Future<ScoreSession?> Function({required bool allowGuest}) openSession;
  Future<void>? _active;
  bool _requested = false;
  bool foreground = true;
  bool accountChanging = false;
  bool get _canPublish => foreground && !accountChanging;

  Future<void> waitForUpload() async {
    try {
      await _active;
    } catch (_) {
      // An interrupted request remains pending with its original owner.
    }
  }

  Future<String?> stateFor(String attemptId) async {
    final rows = await database.query(
      'score_outbox',
      columns: ['state'],
      where: 'attempt_id = ?',
      whereArgs: [attemptId],
    );
    return rows.isEmpty ? null : rows.single['state'] as String;
  }

  Future<void> flush() {
    _requested = true;
    return _active ??= _drain().whenComplete(() => _active = null);
  }

  Future<void> _drain() async {
    while (_requested && _canPublish) {
      _requested = false;
      try {
        await _publishOnce();
      } catch (_) {
        // A user Retry received during an older failed request must get its own
        // pass. No automatic polling: only an explicit flush sets _requested.
        if (!_requested || !_canPublish) rethrow;
      }
    }
  }

  Future<void> _publishOnce() async {
    final pending = await database.rawQuery(
      "SELECT count(*) AS total, count(nullif(owner_id, 'device-guest')) AS bound FROM score_outbox WHERE state = 'pending'",
    );
    final total = pending.single['total'] as int;
    if (!_canPublish || total == 0) return;
    final session = await openSession(
      allowGuest: total > (pending.single['bound'] as int),
    );
    if (session == null) return;
    final rows = await database.query(
      'score_outbox',
      where: "state = 'pending' AND (owner_id IS NULL OR owner_id = ?)",
      whereArgs: [session.owner],
      orderBy: 'rowid',
    );
    for (final row in rows) {
      if (!_canPublish) return;
      final id = row['submission_id'] as String;
      // Bind before any network write. The condition also handles competing flushes.
      final bound = await database.update(
        'score_outbox',
        {'owner_id': session.owner},
        where: "submission_id = ? AND state = 'pending' AND (owner_id IS NULL OR owner_id = ?)",
        whereArgs: [id, session.owner],
      );
      if (!_canPublish) return;
      if (bound == 0) continue;
      final parts = (row['level_key'] as String).split('/v');
      var nextState = 'synced';
      try {
        final receipt = await session.submit({
          'p_submission_id': id,
          'p_level_id': parts.first,
          'p_level_version': int.parse(parts.last),
          'p_steps': row['steps'],
          'p_elapsed_ms': row['elapsed_ms'],
        });
        if (receipt['submission_id'] != id ||
            !const {'accepted', 'duplicate'}.contains(receipt['status'])) {
          throw const FormatException('Unexpected score receipt.');
        }
      } on ScoreRejected {
        nextState = 'rejected';
      }
      await database.update(
        'score_outbox',
        {'state': nextState},
        where: "submission_id = ? AND owner_id = ? AND state = 'pending'",
        whereArgs: [id, session.owner],
      );
    }
  }
}
