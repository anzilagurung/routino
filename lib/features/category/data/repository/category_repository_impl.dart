import 'package:dartz/dartz.dart' hide Task;

import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/firestore_error_mapper.dart';
import '../../domain/entity/category.dart';
import '../../domain/entity/category_params.dart';
import '../../domain/repository/category_repository.dart';
import '../data_source/category_remote_data_source.dart';
import '../model/category_model.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  const CategoryRepositoryImpl(this._remote);

  final CategoryRemoteDataSource _remote;

  @override
  Stream<List<Category>> watchCategories() => _remote.watch().map(
        (models) => models.map((m) => m.toDomain()).toList(),
      );

  @override
  Future<Either<AppException, Category>> createCategory(
    CreateCategoryParams params,
  ) async {
    try {
      final model = CategoryModel(
        id: '', // assigned in remote data source
        name: params.name.trim(),
        colorValue: params.colorValue,
        iconCodePoint: params.iconCodePoint,
        createdAt: DateTime.now(),
        isDefault: false,
      );
      final created = await _remote.create(model);
      return Right(created.toDomain());
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Unit>> deleteCategory(String id) async {
    try {
      await _remote.delete(id);
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }

  @override
  Future<Either<AppException, Unit>> seedDefaultsIfNeeded() async {
    try {
      await _remote.seedDefaultsIfNeeded();
      return const Right(unit);
    } catch (e) {
      return Left(mapFirebaseException(e));
    }
  }
}
