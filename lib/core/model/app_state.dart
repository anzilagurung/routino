import 'package:freezed_annotation/freezed_annotation.dart';

import '../error/app_exception.dart';

part 'app_state.freezed.dart';

/// Generic state envelope used by notifiers that expose a single async value.
///
/// Feature-specific states (e.g. the form state of `AddTaskNotifier`) should
/// define their own freezed unions rather than reaching for this. Use
/// `AppState<T>` when the screen is simply loading → success | failure.
@freezed
abstract class AppState<T> with _$AppState<T> {
  const factory AppState.initial() = _Initial<T>;
  const factory AppState.loading() = _Loading<T>;
  const factory AppState.success(T data) = _Success<T>;
  const factory AppState.failure(AppException error) = _Failure<T>;
}
