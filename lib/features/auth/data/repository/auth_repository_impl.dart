import 'package:dartz/dartz.dart' hide Task;
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/firestore_error_mapper.dart';
import '../../domain/entity/auth_user.dart';
import '../../domain/repository/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._auth);

  final FirebaseAuth _auth;

  @override
  Stream<AuthUser?> watchAuthState() =>
      _auth.authStateChanges().map(_toDomain);

  @override
  AuthUser? get currentUser => _toDomain(_auth.currentUser);

  @override
  Future<Either<AppException, AuthUser>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _toDomain(credential.user);
      if (user == null) return const Left(AppException.notAuthenticated());
      return Right(user);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, AuthUser>> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _toDomain(credential.user);
      if (user == null) return const Left(AppException.notAuthenticated());
      return Right(user);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Unit>> signOut() async {
    try {
      await _auth.signOut();
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  AuthUser? _toDomain(User? user) {
    if (user == null) return null;
    return AuthUser(
      id: user.uid,
      email: user.email,
      isAnonymous: user.isAnonymous,
    );
  }
}
