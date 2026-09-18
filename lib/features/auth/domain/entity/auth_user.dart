import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_user.freezed.dart';

/// Domain-level user. Deliberately narrow — the UI does not need Firebase's
/// full [User] surface.
@freezed
abstract class AuthUser with _$AuthUser {
  const factory AuthUser({
    required String id,
    required String? email,
    required bool isAnonymous,
  }) = _AuthUser;
}
