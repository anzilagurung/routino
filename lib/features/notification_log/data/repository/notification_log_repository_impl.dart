import 'package:dartz/dartz.dart' hide Task;

import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/firestore_error_mapper.dart';
import '../../../task/domain/entity/task.dart';
import '../../../task/domain/service/recurrence_calculator.dart';
import '../../../task/domain/service/reminder_calculator.dart';
import '../../domain/entity/notification_log_entry.dart';
import '../../domain/entity/notification_source.dart';
import '../../domain/repository/notification_log_repository.dart';
import '../data_source/notification_log_remote_data_source.dart';
import '../model/notification_log_entry_model.dart';

class NotificationLogRepositoryImpl implements NotificationLogRepository {
  NotificationLogRepositoryImpl(
    this._remote, {
    RecurrenceCalculator? recurrence,
    ReminderCalculator? reminder,
  })  : _recurrence = recurrence ?? const RecurrenceCalculator(),
        _reminder = reminder ?? const ReminderCalculator();

  final NotificationLogRemoteDataSource _remote;
  final RecurrenceCalculator _recurrence;
  final ReminderCalculator _reminder;

  @override
  Stream<List<NotificationLogEntry>> watchEntries() => _remote.watch().map(
        (models) => models.map((m) => m.toDomain()).toList(),
      );

  @override
  Future<Either<AppException, Unit>> logScheduledForTask(Task task) async {
    try {
      // Only surface the NEXT occurrence's notifications in the log — the
      // notification queue itself still holds the full 30-day rolling
      // window for reliability, but the user's history/inbox should show
      // "what's coming up next", not a month-ahead preview flood.
      // As "today's" upcoming rolls into "delivered", the next boot cycle
      // will add the following occurrence's entries via BootRescheduler.
      final occurrences = _recurrence.nextOccurrenceEntities(task, count: 1);
      final entries = <NotificationLogEntryModel>[];
      for (final occ in occurrences) {
        // Pre-reminder entry.
        entries.add(
          NotificationLogEntryModel(
            id: '${occ.id}#pre',
            title: task.title,
            body: _preBody(task.description, occ.scheduledAt),
            scheduledAt: _reminder.reminderFor(task, occ.scheduledAt),
            source: NotificationSource.reminder.name,
            taskId: task.id,
          ),
        );
        // 1-hour late follow-up entry.
        entries.add(
          NotificationLogEntryModel(
            id: '${occ.id}#late',
            title: 'Still to do: ${task.title}',
            body: _lateBody(occ.scheduledAt),
            scheduledAt: _reminder.lateFollowupFor(occ.scheduledAt),
            source: NotificationSource.lateFollowup.name,
            taskId: task.id,
          ),
        );
      }
      await _remote.upsertBatch(entries);
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Unit>> deleteEntriesForTask(
    String taskId,
  ) async {
    try {
      // Only prune UPCOMING entries — delivered ones are the user's history
      // and should survive both edits and task deletion.
      await _remote.deleteUpcomingByTaskId(taskId);
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Unit>> logOneOff({
    required String title,
    required String body,
    required NotificationSource source,
    DateTime? occurredAt,
    String? taskId,
  }) async {
    try {
      final when = occurredAt ?? DateTime.now();
      final id =
          '${source.name}#${when.millisecondsSinceEpoch}#${title.hashCode}';
      await _remote.add(
        NotificationLogEntryModel(
          id: id,
          title: title,
          body: body,
          scheduledAt: when,
          source: source.name,
          taskId: taskId,
        ),
      );
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Unit>> deleteEntry(String id) async {
    try {
      await _remote.delete(id);
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Unit>> clearAll() async {
    try {
      await _remote.clear();
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  String _preBody(String description, DateTime scheduledAt) {
    final period = scheduledAt.hour >= 12 ? 'PM' : 'AM';
    final hour12 = scheduledAt.hour % 12 == 0 ? 12 : scheduledAt.hour % 12;
    final minute = scheduledAt.minute.toString().padLeft(2, '0');
    final desc = description.trim().isEmpty ? '' : ' — ${description.trim()}';
    return 'Scheduled for $hour12:$minute $period$desc';
  }

  String _lateBody(DateTime scheduledAt) {
    final period = scheduledAt.hour >= 12 ? 'PM' : 'AM';
    final hour12 = scheduledAt.hour % 12 == 0 ? 12 : scheduledAt.hour % 12;
    final minute = scheduledAt.minute.toString().padLeft(2, '0');
    return 'Was scheduled for $hour12:$minute $period — '
        'mark it done when finished.';
  }
}
