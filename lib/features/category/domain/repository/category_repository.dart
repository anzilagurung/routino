import 'package:dartz/dartz.dart' hide Task;

import '../../../../core/error/app_exception.dart';
import '../entity/category.dart';
import '../entity/category_params.dart';

abstract class CategoryRepository {
  Stream<List<Category>> watchCategories();

  Future<Either<AppException, Category>> createCategory(
    CreateCategoryParams params,
  );

  Future<Either<AppException, Unit>> deleteCategory(String id);

  /// Idempotent — seeds the built-in categories if they aren't present yet.
  Future<Either<AppException, Unit>> seedDefaultsIfNeeded();
}
