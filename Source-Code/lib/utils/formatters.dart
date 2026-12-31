import 'package:intl/intl.dart';

abstract final class AppFormatters {
  static final DateFormat _shortDate = DateFormat('d MMM yyyy');
  static final DateFormat _dateTime = DateFormat('d MMM yyyy, h:mm a');
  static final DateFormat _fileStamp = DateFormat('yyyyMMdd_HHmmss');

  static String date(DateTime dt) => _shortDate.format(dt);
  static String dateTime(DateTime dt) => _dateTime.format(dt);
  static String fileTimestamp(DateTime dt) => _fileStamp.format(dt);

  static String dateOnlyIso(DateTime dt) {
    final normalized = DateTime(dt.year, dt.month, dt.day);
    return normalized.toIso8601String();
  }

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static String relativeDue(DateTime dueDate, {DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    final target = dateOnly(dueDate);
    final diff = target.difference(today).inDays;
    if (diff < -1) return '${-diff} days overdue';
    if (diff == -1) return '1 day overdue';
    if (diff == 0) return 'Due today';
    if (diff == 1) return 'Due tomorrow';
    return 'Due in $diff days';
  }

  static String fileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static List<String> parseTags(String raw) {
    final seen = <String>{};
    final result = <String>[];
    for (final part in raw.split(',')) {
      final tag = part.trim();
      if (tag.isNotEmpty) {
        final key = tag.toLowerCase();
        if (seen.add(key)) {
          result.add(tag);
        }
      }
    }
    return result;
  }

  static String normalizeTags(Iterable<String> tags) {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in tags) {
      final tag = raw.trim();
      if (tag.isNotEmpty) {
        final key = tag.toLowerCase();
        if (seen.add(key)) {
          result.add(tag);
        }
      }
    }
    return result.join(', ');
  }
}
