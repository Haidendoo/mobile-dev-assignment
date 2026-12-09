import 'dart:convert';

import 'package:sqflite/sqflite.dart';

/// Switches the active campaign projection atomically; snapshots stay on device.
class CampaignProfileStore {
  CampaignProfileStore(this.db);
  final Database db;
  static const activeKey = 'campaign.active-profile.v1';
  String key(String? owner) => owner == null ? 'device-guest' : 'user:$owner';

  /// True only when the active campaign projection was replaced and needs reload.
  /// Adopting a device guest changes ownership while retaining the live attempt.
  Future<bool> activate(
    String? owner, {
    bool adoptGuest = false,
  }) => db.transaction((tx) async {
    final next = key(owner);
    final active = await tx.query(
      'metadata',
      where: 'key = ?',
      whereArgs: [activeKey],
    );
    var previous = active.isEmpty ? null : active.single['value'] as String;
    if (previous == null) {
      final owners = await tx.rawQuery(
        "SELECT DISTINCT owner_id FROM score_outbox WHERE owner_id IS NOT NULL AND owner_id <> 'device-guest'",
      );
      if (owners.length == 1) {
        final legacy = owners.single['owner_id'] as String;
        await tx.update('score_outbox', {
          'owner_id': legacy,
        }, where: 'owner_id IS NULL');
        if ('user:$legacy' != next) previous = 'user:$legacy';
      }
    }
    if (previous == next) return false;
    // Adopt an existing installation exactly once into its restored identity.
    if (previous == null) {
      if (owner != null) {
        await tx.update('score_outbox', {
          'owner_id': owner,
        }, where: 'owner_id IS NULL');
      } else {
        await tx.update('score_outbox', {
          'owner_id': 'device-guest',
        }, where: 'owner_id IS NULL');
      }
    } else {
      final save = await tx.query('campaign_save');
      final progress = await tx.query('progress');
      final story = await tx.query(
        'metadata',
        where: 'key = ?',
        whereArgs: ['story.v1'],
      );
      await tx.insert('metadata', {
        'key': 'campaign.profile/$previous',
        'value': jsonEncode({
          'save': save,
          'progress': progress,
          'story': story,
        }),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      final stored = await tx.query(
        'metadata',
        where: 'key = ?',
        whereArgs: ['campaign.profile/$next'],
      );
      final snapshot = stored.isEmpty
          ? null
          : jsonDecode(stored.single['value'] as String) as Map;
      if (previous == 'device-guest' &&
          adoptGuest &&
          owner != null &&
          snapshot == null) {
        await tx.update('score_outbox', {
          'owner_id': owner,
        }, where: "owner_id = 'device-guest' OR owner_id IS NULL");
        await tx.delete(
          'metadata',
          where: 'key = ?',
          whereArgs: ['campaign.profile/device-guest'],
        );
        await tx.insert('metadata', {
          'key': activeKey,
          'value': next,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        return false;
      }
      // A device-only guest may be adopted by its first online identity, never by
      // a different linked account merely signing in.
      await tx.delete('campaign_save');
      await tx.delete('progress');
      await tx.delete('metadata', where: 'key = ?', whereArgs: ['story.v1']);
      if (snapshot != null) {
        for (final row in snapshot['save'] as List) {
          await tx.insert(
            'campaign_save',
            Map<String, Object?>.from(row as Map),
          );
        }
        for (final row in snapshot['progress'] as List) {
          await tx.insert('progress', Map<String, Object?>.from(row as Map));
        }
        for (final row in snapshot['story'] as List) {
          await tx.insert('metadata', Map<String, Object?>.from(row as Map));
        }
      }
    }
    await tx.insert('metadata', {
      'key': activeKey,
      'value': next,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    return previous != null;
  });
}
