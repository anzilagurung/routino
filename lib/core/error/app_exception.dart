import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_exception.freezed.dart';

/// Normalized error transport used across every repository.
///
/// Mirrors the role that `NetworkExceptions` plays in the reference
/// architecture — but framed in terms of the failure modes we actually care
/// about (Firebase, local scheduling, permissions, validation) rather than
/// HTTP status codes.
@freezed
abstract class AppException with _$AppException implements Exception {
  const factory AppException.notAuthenticated() = _NotAuthenticated;
  const factory AppException.permissionDenied() = _PermissionDenied;
  const factory AppException.notFound(String what) = _NotFound;
  const factory AppException.network() = _Network;
  const factory AppException.firebase(String message) = _Firebase;
  const factory AppException.notificationScheduling(String message) =
      _NotificationScheduling;
  const factory AppException.validation(String message) = _Validation;
  const factory AppException.unexpected([String? message]) = _Unexpected;

  const AppException._();

  /// A user-facing message. Never surface `toString()` output directly to the
  /// UI — use this instead.
  String get displayMessage => when(
        notAuthenticated: () => 'Please sign in to continue.',
        permissionDenied: () => "You don't have permission to do that.",
        notFound: (what) => '$what not found.',
        network: () => 'No internet connection.',
        firebase: (m) => m,
        notificationScheduling: (m) => 'Could not schedule reminder: $m',
        validation: (m) => m,
        unexpected: (m) => m ?? 'Something went wrong. Please try again.',
      );
}
