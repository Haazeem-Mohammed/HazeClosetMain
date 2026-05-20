import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/dummy_data.dart';

class FirebaseSetupService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<void> uploadDummyDataIfEmpty() async {
    try {
      // 1. Upload Products
      final productsSnapshot = await _db.collection('products').limit(1).get();
      if (productsSnapshot.docs.isEmpty) {
        debugPrint("Uploading Products to Firestore...");
        for (var product in DummyData.products) {
          await _db.collection('products').doc(product.id).set(product.toJson());
        }
        debugPrint("Products uploaded successfully.");
      }

      // 2. Upload Categories
      final categoriesSnapshot = await _db.collection('categories').limit(1).get();
      if (categoriesSnapshot.docs.isEmpty) {
        debugPrint("Uploading Categories to Firestore...");
        // DummyData.categories is a List<String>. We store them as documents.
        for (var category in DummyData.categories) {
          await _db.collection('categories').doc(category).set({
            'name': category,
            'imageUrl': 'https://via.placeholder.com/150',
          });
        }
        debugPrint("Categories uploaded successfully.");
      }

      // 3. Upload Brands
      final brandsSnapshot = await _db.collection('brands').limit(1).get();
      if (brandsSnapshot.docs.isEmpty) {
        debugPrint("Uploading Brands to Firestore...");
        for (var brand in DummyData.brands) {
          await _db.collection('brands').doc(brand.id).set({
            'id': brand.id,
            'name': brand.name,
            'logo': brand.logo,
            'productCount': brand.productCount,
          });
        }
        debugPrint("Brands uploaded successfully.");
      }

      // 4. Create Dummy User & Upload Dummy Cart Items
      final dummyUserId = 'dummy_test_user_123';
      final dummyUserSnapshot = await _db.collection('users').doc(dummyUserId).get();
      if (!dummyUserSnapshot.exists) {
        debugPrint("Creating Dummy User and Cart Items...");
        
        // Setup User Document
        await _db.collection('users').doc(dummyUserId).set({
          'firstName': 'Test',
          'lastName': 'User',
          'email': 'testuser@example.com',
          'phone': '+1234567890',
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Setup User's Cart Subcollection
        if (DummyData.products.length >= 2) {
          final cartRef = _db.collection('users').doc(dummyUserId).collection('cart');
          final product1 = DummyData.products[0];
          final product2 = DummyData.products[1];

          await cartRef.doc(product1.id).set({
            'productId': product1.id,
            'quantity': 2,
            'selectedColor': (product1.colors != null && product1.colors!.isNotEmpty) ? product1.colors!.first : null,
            'selectedSize': (product1.sizes != null && product1.sizes!.isNotEmpty) ? product1.sizes!.first : null,
          });

          await cartRef.doc(product2.id).set({
            'productId': product2.id,
            'quantity': 1,
            'selectedColor': (product2.colors != null && product2.colors!.isNotEmpty) ? product2.colors!.first : null,
            'selectedSize': (product2.sizes != null && product2.sizes!.isNotEmpty) ? product2.sizes!.first : null,
          });
        }
        debugPrint("Dummy User and Cart Items uploaded successfully.");
      }

    } catch (e) {
      debugPrint("Error uploading dummy data: $e");
    }
  }
}
