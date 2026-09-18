import '../../task/domain/entity/task_occurrence.dart';

/// `flutter_local_notifications` uses 32-bit integer IDs. We derive them
/// deterministically from `TaskOccurrence.id` so the same occurrence always
/// hashes to the same notification id — critical for cancel/update.
class NotificationIdGenerator {
  const NotificationIdGenerator();

  int forOccurrence(TaskOccurrence occurrence) => _hash32(occurrence.id);

  /// Distinct id for the 1-hour late follow-up, so it can be cancelled
  /// independently of the pre-reminder.
  int forOccurrenceLate(TaskOccurrence occurrence) =>
      _hash32('${occurrence.id}#late');

  int forOccurrenceId(String occurrenceId) => _hash32(occurrenceId);

  /// FNV-1a 32-bit hash — stable across platforms, no allocations, fits in a
  /// signed 32-bit int (we mask to positive to avoid platform-specific
  /// negative-id handling).
  int _hash32(String input) {
    var hash = 0x811C9DC5;
    for (final code in input.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash;
  }
}
