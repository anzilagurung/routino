import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entity/category.dart';

/// Firestore ↔ domain mapper for [Category].
///
/// The reference architecture uses `@freezed + @JsonSerializable + toDomain()`
/// models. Firestore doesn't need `fromJson(Map<String,dynamic>)` per se — we
/// map straight from `DocumentSnapshot` — so this stays a lightweight class.
class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconCodePoint,
    required this.createdAt,
    required this.isDefault,
  });

  factory CategoryModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return CategoryModel(
      id: doc.id,
      name: (data['name'] ?? '') as String,
      colorValue: (data['colorValue'] ?? 0xFF64748B) as int,
      iconCodePoint:
          (data['iconCodePoint'] ?? 0xe15e /* category_outlined */) as int,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isDefault: (data['isDefault'] ?? false) as bool,
    );
  }

  final String id;
  final String name;
  final int colorValue;
  final int iconCodePoint;
  final DateTime createdAt;
  final bool isDefault;

  Category toDomain() => Category(
        id: id,
        name: name,
        colorValue: colorValue,
        iconCodePoint: iconCodePoint,
        createdAt: createdAt,
        isDefault: isDefault,
      );

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'colorValue': colorValue,
        'iconCodePoint': iconCodePoint,
        'createdAt': Timestamp.fromDate(createdAt),
        'isDefault': isDefault,
      };
}
