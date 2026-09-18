import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/config/app_config.dart';
import '../../domain/default_categories.dart';
import '../model/category_model.dart';

/// Talks directly to Firestore. Throws — the repository converts to
/// [AppException] at the boundary.
class CategoryRemoteDataSource {
  CategoryRemoteDataSource({
    required FirebaseFirestore firestore,
    required String userId,
  })  : _firestore = firestore,
        _userId = userId;

  final FirebaseFirestore _firestore;
  final String _userId;

  CollectionReference<Map<String, dynamic>> get _collection => _firestore
      .collection(AppConfig.usersCollection)
      .doc(_userId)
      .collection(AppConfig.categoriesSubcollection);

  Stream<List<CategoryModel>> watch() {
    return _collection.orderBy('name').snapshots().map(
          (snap) => snap.docs.map(CategoryModel.fromDoc).toList(),
        );
  }

  Future<CategoryModel> create(CategoryModel model) async {
    final doc = _collection.doc();
    final withId = CategoryModel(
      id: doc.id,
      name: model.name,
      colorValue: model.colorValue,
      iconCodePoint: model.iconCodePoint,
      createdAt: model.createdAt,
      isDefault: model.isDefault,
    );
    await doc.set(withId.toFirestore());
    return withId;
  }

  Future<void> delete(String id) => _collection.doc(id).delete();

  /// Seeds built-in categories using fixed ids so this operation is
  /// idempotent — re-running never creates duplicates.
  Future<void> seedDefaultsIfNeeded() async {
    final batch = _firestore.batch();
    var wrote = false;
    for (final defaults in defaultCategories) {
      final ref = _collection.doc(defaults.id);
      final existing = await ref.get();
      if (existing.exists) continue;
      wrote = true;
      batch.set(ref, {
        'name': defaults.name,
        'colorValue': defaults.color.toARGB32(),
        'iconCodePoint': defaults.icon.codePoint,
        'createdAt': FieldValue.serverTimestamp(),
        'isDefault': true,
      });
    }
    if (wrote) await batch.commit();
  }
}
