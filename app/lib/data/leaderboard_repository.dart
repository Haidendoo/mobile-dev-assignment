import 'dart:convert';

import 'package:sqflite/sqflite.dart';

class RankedScore {
  RankedScore.fromJson(Map<String, dynamic> row)
    : rank = row['rank'] as int,
      name = row['display_name'] as String,
      steps = row['steps'] as int,
      elapsedMs = row['elapsed_ms'] as int;
  final int rank;
  final String name;
  final int steps;
  final int elapsedMs;
}

class Leaderboard {
  Leaderboard.fromJson(Map<String, dynamic> value)
    : levelId = value['level_id'] as String,
      version = value['level_version'] as int,
      updated = DateTime.parse(value['generated_at'] as String),
      entries = (value['entries'] as List)
          .cast<Map<String, dynamic>>()
          .map(RankedScore.fromJson)
          .toList();
  final String levelId;
  final int version;
  final DateTime updated;
  final List<RankedScore> entries;
}

typedef LevelRead = Future<Map<String, dynamic>> Function(String, int);
typedef LevelActivity = ({int players, int finishes});
typedef OnlineBest = ({int steps, int elapsedMs});

class LeaderboardRepository {
  LeaderboardRepository(this.db, this.fetch, {this.stats, this.personal});
  final Database db;
  final LevelRead fetch;
  final LevelRead? stats;
  final LevelRead? personal;

  Future<LevelActivity?> activity(String level, int version) async {
    final json = await stats?.call(level, version);
    if (json == null) return null;
    return (players: json['players'] as int, finishes: json['finishes'] as int);
  }

  Future<OnlineBest?> personalBest(String level, int version) async {
    final json = await personal?.call(level, version);
    final best = json?['best'];
    if (best == null) return null;
    return (steps: best['steps'] as int, elapsedMs: best['elapsed_ms'] as int);
  }

  Future<Leaderboard?> cached(String level, int version) async {
    final rows = await db.query(
      'metadata',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['ranking/$level/v$version'],
    );
    if (rows.isEmpty) return null;
    return Leaderboard.fromJson(jsonDecode(rows.single['value'] as String));
  }

  Future<Leaderboard> refresh(String level, int version) async {
    final json = await fetch(level, version);
    final board = Leaderboard.fromJson(json);
    if (board.levelId != level || board.version != version) {
      throw const FormatException('Unexpected ranking level.');
    }
    await db.transaction((tx) async {
      final key = 'ranking/$level/v$version';
      final old = await tx.query(
        'metadata',
        where: 'key = ?',
        whereArgs: [key],
      );
      if (old.isNotEmpty) {
        try {
          final stored = jsonDecode(old.single['value'] as String);
          if (stored is Map &&
              DateTime.tryParse('${stored['generated_at']}')
                      ?.isAfter(board.updated) ==
                  true) {
            return;
          }
        } on FormatException {
          // Replace a malformed cache with the successful response.
        }
      }
      await tx.insert('metadata', {
        'key': key,
        'value': jsonEncode(json),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    return board;
  }
}
