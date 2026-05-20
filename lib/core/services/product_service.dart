import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../models/product_model.dart';

/// Clean Architecture — Data Layer
/// Handles all Firestore operations for the "products" collection.
/// Images are stored as Firebase Storage HTTPS URLs inside each product doc.
class ProductService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'products';

  // ── Real-time Stream (use with StreamBuilder) ──────────────────────────────
  /// Streams ALL products in real-time. Use [StreamBuilder] in the UI.
  static Stream<List<ProductModel>> watchAll() {
    return _db.collection(_collection).snapshots().map(
          (snap) => snap.docs
              .map((doc) => ProductModel.fromJson(
                    doc.data(),
                    doc.id,
                  ))
              .toList(),
        );
  }

  /// Streams products filtered by [category].
  static Stream<List<ProductModel>> watchByCategory(String category) {
    return _db
        .collection(_collection)
        .where('category', isEqualTo: category)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ProductModel.fromJson(
                    doc.data(),
                    doc.id,
                  ))
              .toList(),
        );
  }

  // ── One-shot Futures (use with FutureBuilder) ──────────────────────────────
  /// Fetches a paginated list of products. Default page size: 20.
  static Future<List<ProductModel>> fetchPage({
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      Query query = _db.collection(_collection).limit(limit);
      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }
      final snap = await query.get();
      return snap.docs
          .map((doc) => ProductModel.fromJson(
                doc.data() as Map<String, dynamic>,
                doc.id,
              ))
          .toList();
    } catch (e) {
      debugPrint('ProductService.fetchPage error: $e');
      rethrow;
    }
  }

  /// Fetches a single product by [id].
  static Future<ProductModel?> fetchById(String id) async {
    try {
      final doc = await _db.collection(_collection).doc(id).get();
      if (!doc.exists) return null;
      return ProductModel.fromJson(doc.data() as Map<String, dynamic>, doc.id);
    } catch (e) {
      debugPrint('ProductService.fetchById error: $e');
      rethrow;
    }
  }

  /// Fetches products by [category] (one-shot).
  static Future<List<ProductModel>> fetchByCategory(String category) async {
    try {
      final snap = await _db
          .collection(_collection)
          .where('category', isEqualTo: category)
          .get();
      return snap.docs
          .map((doc) => ProductModel.fromJson(
                doc.data(),
                doc.id,
              ))
          .toList();
    } catch (e) {
      debugPrint('ProductService.fetchByCategory error: $e');
      rethrow;
    }
  }
}
