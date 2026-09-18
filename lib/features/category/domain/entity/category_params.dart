import 'package:freezed_annotation/freezed_annotation.dart';

part 'category_params.freezed.dart';

@freezed
abstract class CreateCategoryParams with _$CreateCategoryParams {
  const factory CreateCategoryParams({
    required String name,
    required int colorValue,
    required int iconCodePoint,
  }) = _CreateCategoryParams;
}
