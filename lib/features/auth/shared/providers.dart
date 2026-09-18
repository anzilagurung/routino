import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/shared/providers.dart';
import '../data/repository/auth_repository_impl.dart';
import '../domain/entity/auth_user.dart';
import '../domain/repository/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(ref.watch(firebaseAuthProvider)),
);

/// Live stream of the domain-level [AuthUser]. Prefer this to
/// `authStateChangesProvider` (which returns Firebase's `User`) so UI code
/// never sees Firebase types.
final authUserStreamProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authRepositoryProvider).watchAuthState(),
);
