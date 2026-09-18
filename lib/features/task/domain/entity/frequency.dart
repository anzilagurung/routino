/// Task frequency — the shape of the recurrence.
///
/// `once` is the PRD's "Default" bucket. Named `once` internally because it's
/// unambiguous, and `Frequency.default` would collide with the Dart keyword.
enum Frequency {
  once,
  daily,
  weekly,
  monthly;

  String get label {
    switch (this) {
      case Frequency.once:
        return 'One-time';
      case Frequency.daily:
        return 'Daily';
      case Frequency.weekly:
        return 'Weekly';
      case Frequency.monthly:
        return 'Monthly';
    }
  }

  static Frequency fromStorage(String? value) {
    return Frequency.values.firstWhere(
      (f) => f.name == value,
      orElse: () => Frequency.once,
    );
  }
}
