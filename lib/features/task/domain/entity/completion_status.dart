/// Filter axis for "which completion state?" on the All Tasks screen.
enum CompletionStatus {
  all,
  pending,
  completed;

  String get label {
    switch (this) {
      case CompletionStatus.all:
        return 'All';
      case CompletionStatus.pending:
        return 'Pending';
      case CompletionStatus.completed:
        return 'Completed';
    }
  }
}
