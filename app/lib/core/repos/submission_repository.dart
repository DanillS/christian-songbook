import 'dart:convert';

import '../db/app_database.dart';

class SubmissionRecord {
  const SubmissionRecord({
    required this.id,
    required this.type,
    required this.payload,
    required this.status,
    required this.createdAt,
    this.comment,
  });

  final int id;
  final String type;
  final Map<String, dynamic> payload;
  final String status;
  final int createdAt;
  final String? comment;
}

/// Local store + offline queue for user submissions.
class SubmissionRepository {
  SubmissionRepository(this._database);

  final AppDatabase _database;

  Future<int> create({
    required String type,
    required Map<String, dynamic> payload,
    String status = 'queued',
    String? comment,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    _database.db.execute(
      'INSERT INTO submission(type, payload, status, moderator_comment, created_at, updated_at)'
      ' VALUES (?, ?, ?, ?, ?, ?)',
      [type, jsonEncode(payload), status, comment, now, now],
    );
    return _database.db.lastInsertRowId;
  }

  Future<void> setStatus(int id, String status, {String? comment}) async {
    _database.db.execute(
      'UPDATE submission SET status = ?, moderator_comment = ?, updated_at = ? WHERE id = ?',
      [status, comment, DateTime.now().millisecondsSinceEpoch, id],
    );
  }

  Future<List<SubmissionRecord>> list() async {
    final rows = _database.db.select('''
      SELECT id, type, payload, status, moderator_comment, created_at
      FROM submission
      ORDER BY created_at DESC
    ''');

    return rows.map((row) {
      Map<String, dynamic> payload = const {};
      try {
        final decoded = jsonDecode(row['payload'] as String);
        if (decoded is Map<String, dynamic>) payload = decoded;
      } on FormatException {
        // keep empty payload
      }
      return SubmissionRecord(
        id: row['id'] as int,
        type: row['type'] as String,
        payload: payload,
        status: row['status'] as String,
        createdAt: row['created_at'] as int,
        comment: row['moderator_comment'] as String?,
      );
    }).toList();
  }

  Future<int> pendingCount() async {
    final rows = _database.db.select(
      "SELECT COUNT(*) AS c FROM submission WHERE status IN ('queued', 'pending', 'changes_requested')",
    );
    return rows.first['c'] as int;
  }
}
