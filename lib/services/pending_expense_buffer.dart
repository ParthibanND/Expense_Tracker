import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import 'hive_service.dart';

/// A reliable file-based buffer for saving "Later" expenses when the app is
/// completely killed.  Hive cannot be safely opened from the background isolate
/// spawned by flutter_local_notifications, so we write the raw JSON payload to
/// a temporary file instead.  On next app startup main.dart reads the buffer
/// and moves each entry into the pending_expenses Hive box.
///
/// File location:  app's temporary directory / pending_later_buffer.json
class PendingExpenseBuffer {
  static File? _file;

  /// Lazy-init the file handle using [directory].
  static Future<File> _getFile(Directory directory) async {
    if (_file == null) {
      final dir = directory;
      if (!await dir.exists()) await dir.create(recursive: true);
      _file = File('${dir.path}/pending_later_buffer.json');
    }
    return _file!;
  }

  /// Append a raw JSON payload string to the buffer file.
  /// Each line is one JSON object so we can safely append without parsing
  /// the whole file each time.
  static Future<void> appendPayload({
    required Directory directory,
    required String payload,
  }) async {
    try {
      final file = await _getFile(directory);
      await file.writeAsString(
        '${payload}\n',
        mode: FileMode.append,
      );
      debugPrint('[PendingExpenseBuffer] Appended payload to buffer');
    } catch (e, st) {
      debugPrint('[PendingExpenseBuffer] Error appending payload: $e\n$st');
    }
  }

  /// Read all pending payloads from the buffer file, parse them into [Expense]
  /// objects, save them to the Hive pending box, then clear the file.
  ///
  /// Call this from main.dart immediately after HiveService.initializeHive().
  static Future<void> flushToHive(Directory directory) async {
    try {
      final file = await _getFile(directory);
      if (!await file.exists()) return;

      final content = await file.readAsString();
      if (content.trim().isEmpty) {
        await file.delete();
        return;
      }

      final lines = content
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty);

      int saved = 0;
      for (final line in lines) {
        try {
          final map = jsonDecode(line) as Map<String, dynamic>;
          final expense = Expense(
            id: map['id'] as String,
            amount: (map['amount'] as num).toDouble(),
            category: map['category'] as String,
            note: map['note'] as String,
            date: DateTime.parse(map['date'] as String),
            paymentMethod: map['paymentMethod'] as String,
          );
          await HiveService.savePendingExpense(expense);
          saved++;
          debugPrint('[PendingExpenseBuffer] Flushed expense: ${expense.id}');
        } catch (e) {
          debugPrint('[PendingExpenseBuffer] Error parsing line: $e\nLine: $line');
        }
      }

      // Remove the buffer file after successful flush
      await file.delete();
      debugPrint('[PendingExpenseBuffer] Flushed $saved expenses to Hive');
    } catch (e, st) {
      debugPrint('[PendingExpenseBuffer] Error flushing buffer: $e\n$st');
    }
  }
}