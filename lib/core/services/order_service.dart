import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../models/product_model.dart';

/// Clean Architecture — Data Layer
/// Handles all Firestore operations for the top-level "orders" collection.
///
/// Firestore document schema (orders/{orderId}):
/// {
///   orderId:       String   — e.g. "ORD-1713260000000"
///   userId:        String   — Firebase Auth UID
///   items:         List     — [{productId, name, image, price, quantity, selectedColor, selectedSize}]
///   totalAmount:   double   — full order total (subtotal + shipping + tax)
///   orderDate:     String   — ISO-8601 timestamp
///   status:        String   — "pending" on creation
///   paymentMethod: String   — chosen payment method label
///   shippingAddress: Map    — snapshot of the chosen address at order time
/// }
class OrderService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _ordersCollection = 'orders';

  // ── Place Order ────────────────────────────────────────────────────────────
  /// Creates a new document in the top-level **orders** collection AND
  /// mirrors it under **users/{uid}/orders** for per-user queries.
  ///
  /// Returns the generated [orderId] string, or throws on failure.
  static Future<String> placeOrder({
    required List<CartItemModel> cartItems,
    required double totalAmount,
    required String paymentMethod,
    Map<String, dynamic>? shippingAddress,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid ?? 'guest';

    // Generate a deterministic, readable order ID
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final orderId = 'ORD-$timestamp';

    // Serialize cart items into a plain list — safe to store in Firestore
    final itemsPayload = cartItems.map((item) {
      return {
        'productId':     item.product.id,
        'name':          item.product.name,
        'brand':         item.product.brand,
        'image':         item.product.image,       // Firebase Storage HTTPS URL
        'price':         item.product.price,
        'quantity':      item.quantity,
        'selectedColor': item.selectedColor,
        'selectedSize':  item.selectedSize,
        'itemTotal':     item.totalPrice,
      };
    }).toList();

    final orderDoc = {
      'orderId':         orderId,
      'userId':          uid,
      'items':           itemsPayload,
      'totalAmount':     totalAmount,
      'orderDate':       DateTime.now().toIso8601String(),
      'status':          'pending',               // ← required status
      'paymentMethod':   paymentMethod,
      'shippingAddress': shippingAddress ?? {},
      'createdAt':       FieldValue.serverTimestamp(),
    };

    try {
      final batch = _db.batch();

      // 1. Top-level orders collection (for admin queries, reporting)
      final topLevelRef = _db.collection(_ordersCollection).doc(orderId);
      batch.set(topLevelRef, orderDoc);

      // 2. Per-user sub-collection (for user order history)
      if (uid != 'guest') {
        final userOrderRef = _db
            .collection('users')
            .doc(uid)
            .collection('orders')
            .doc(orderId);
        batch.set(userOrderRef, orderDoc);
      }

      await batch.commit();
      debugPrint('✅ Order placed: $orderId');
      return orderId;
    } on FirebaseException catch (e) {
      debugPrint('🔥 OrderService.placeOrder Firebase error [${e.code}]: ${e.message}');
      rethrow;
    } catch (e) {
      debugPrint('🔥 OrderService.placeOrder unexpected error: $e');
      rethrow;
    }
  }

  // ── Fetch Orders (current user) ────────────────────────────────────────────
  /// Returns a real-time stream of the current user's orders, newest first.
  static Stream<List<Map<String, dynamic>>> watchUserOrders() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Stream.empty();

    return _db
        .collection(_ordersCollection)
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snap) {
          final docs = snap.docs.map((doc) => doc.data()).toList();
          // Sort locally to avoid needing a Firestore composite index
          docs.sort((a, b) {
            final tA = a['createdAt'] as Timestamp?;
            final tB = b['createdAt'] as Timestamp?;
            if (tA == null || tB == null) return 0;
            return tB.compareTo(tA);
          });
          return docs;
        });
  }

  /// One-shot fetch of the current user's orders from the top-level collection.
  static Future<List<Map<String, dynamic>>> fetchUserOrders() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];
    final snap = await _db
        .collection(_ordersCollection)
        .where('userId', isEqualTo: uid)
        .get();
    final docs = snap.docs.map((doc) => doc.data()).toList();
    // Sort locally to avoid needing a Firestore composite index
    docs.sort((a, b) {
      final tA = a['createdAt'] as Timestamp?;
      final tB = b['createdAt'] as Timestamp?;
      if (tA == null || tB == null) return 0;
      return tB.compareTo(tA);
    });
    return docs;
  }

  // ── Update Order Status ────────────────────────────────────────────────────
  /// Updates the [status] field of an order (e.g., "shipped", "delivered").
  static Future<void> updateStatus(String orderId, String status) async {
    try {
      await _db.collection(_ordersCollection).doc(orderId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('OrderService.updateStatus error: $e');
      rethrow;
    }
  }
}
