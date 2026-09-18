import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/shared/providers.dart';
import '../data/data_source/category_remote_data_source.dart';
import '../data/repository/category_repository_impl.dart';
import '../domain/entity/category.dart';
import '../domain/repository/category_repository.dart';

final categoryRemoteDataSourceProvider =
    Provider<CategoryRemoteDataSource?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  return CategoryRemoteDataSource(
    firestore: ref.watch(firestoreProvider),
    userId: userId,
  );
});

final categoryRepositoryProvider = Provider<CategoryRepository?>((ref) {
  final remote = ref.watch(categoryRemoteDataSourceProvider);
  if (remote == null) return null;
  return CategoryRepositoryImpl(remote);
});

/// Live stream of the signed-in user's categories. Emits an empty list while
/// signed out rather than throwing — the UI treats this as "nothing to show".
final categoriesStreamProvider = StreamProvider<List<Category>>((ref) {
  final repo = ref.watch(categoryRepositoryProvider);
  if (repo == null) return Stream.value(const []);
  return repo.watchCategories();
});

/// Kicks off default-category seeding whenever the user signs in.
final categorySeederProvider = FutureProvider<void>((ref) async {
  final repo = ref.watch(categoryRepositoryProvider);
  if (repo == null) return;
  final result = await repo.seedDefaultsIfNeeded();
  result.fold((err) => throw err, (_) {});
});
