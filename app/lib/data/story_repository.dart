import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/story.dart';

class StoryRepository {
  StoryRepository(this.db);
  final Database db;

  Future<List<StoryScene>> scenes() async {
    final json = jsonDecode(
      await rootBundle.loadString('assets/data/story.json'),
    ) as Map;
    if (json['schema_version'] != 1) {
      throw const FormatException('Unknown story version');
    }
    return (json['scenes'] as List)
        .map((scene) => StoryScene.fromJson(Map<String, dynamic>.from(scene)))
        .toList();
  }

  Future<({Set<String> handled, StoryCursor? cursor})> load() async {
    final rows = await db.query(
      'metadata',
      where: 'key = ?',
      whereArgs: ['story.v1'],
    );
    if (rows.isEmpty) return (handled: <String>{}, cursor: null);
    final json = jsonDecode(rows.single['value'] as String) as Map;
    return (
      handled: Set<String>.from(json['handled'] as List),
      cursor: json['cursor'] == null
          ? null
          : StoryCursor.fromJson(Map<String, dynamic>.from(json['cursor'])),
    );
  }

  Future<void> save(Set<String> handled, StoryCursor? cursor) async {
    await db.insert('metadata', {
      'key': 'story.v1',
      'value': jsonEncode({
        'handled': handled.toList(),
        'cursor': cursor?.toJson(),
      }),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
