import 'package:freezed_annotation/freezed_annotation.dart';

part 'category.freezed.dart';

/// A task category. Both built-in defaults and user-created categories share
/// this shape — the difference is [isDefault], which prevents accidental
/// deletion of the seed set.
@freezed
abstract class Category with _$Category {
  const factory Category({
    required String id,
    required String name,
    required int colorValue,
    required int iconCodePoint,
    required DateTime createdAt,
    @Default(false) bool isDefault,
  }) = _Category;
}
