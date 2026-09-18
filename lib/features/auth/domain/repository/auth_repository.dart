import 'package:dartz/dartz.dart' hide Task;

import '../../../../core/error/app_exception.dart';
import '../entity/auth_user.dart';

abstract class AuthRepository {
  Stream<AuthUser?> watchAuthState();

  AuthUser? get currentUser;

  Future<Either<AppException, AuthUser>> signInWithEmail({
    required String email,
    required String password,
  });

  Future<Either<AppException, AuthUser>> signUpWithEmail({
    required String email,
    required String password,
  });

  Future<Either<AppException, Unit>> signOut();
}
