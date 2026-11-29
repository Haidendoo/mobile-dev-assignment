import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'account_repository.dart';

class EmailOperation {
  const EmailOperation(this.mode, this.sourceId, this.sentAt);

  final EmailMode mode;
  final String? sourceId;
  final DateTime sentAt;
}

class AccountOperationStore {
  const AccountOperationStore(this.db);
  final Database db;
  static const _key = 'profile_email_operation';

  Future<EmailOperation?> read() async {
    final rows = await db.query(
      'metadata',
      where: 'key = ?',
      whereArgs: [_key],
    );
    if (rows.isEmpty) return null;
    final json =
        jsonDecode(rows.single['value'] as String) as Map<String, dynamic>;
    return EmailOperation(
      EmailMode.values.byName(json['mode'] as String),
      json['source_id'] as String?,
      DateTime.parse(json['sent_at'] as String),
    );
  }

  Future<void> write(EmailOperation? value) async {
    if (value == null) {
      await db.delete('metadata', where: 'key = ?', whereArgs: [_key]);
    } else {
      await db.insert('metadata', {
        'key': _key,
        'value': jsonEncode({
          'mode': value.mode.name,
          'source_id': value.sourceId,
          'sent_at': value.sentAt.toUtc().toIso8601String(),
        }),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }
}
