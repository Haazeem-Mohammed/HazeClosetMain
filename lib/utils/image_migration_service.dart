import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// A utility service to migrate product images from local asset paths to Firebase Storage URLs.
class ImageMigrationService {
  /// Automatically fetches all products, matches their asset file name with Firebase Storage,
  /// and updates the Firestore document with the new `imageUrl`.
  static Future<void> migrateProductImages() async {
    try {
      debugPrint('🚀 Starting product image migration...');
      final firestore = FirebaseFirestore.instance;
      final storage = FirebaseStorage.instance;

      final productsSnapshot = await firestore.collection('products').get();
      debugPrint('📦 Found ${productsSnapshot.docs.length} products to check.');

      int successCount = 0;
      int errorCount = 0;

      for (var doc in productsSnapshot.docs) {
        try {
          final data = doc.data();
          
          // Check if the old 'image' field exists
          if (!data.containsKey('image')) {
            debugPrint('⚠️ Skipping ${doc.id}: No "image" field found.');
            continue;
          }

          final currentImagePath = data['image'] as String;
          
          // Skip if it's already a network URL
          if (currentImagePath.startsWith('http')) {
            debugPrint('⏭️ Skipping ${doc.id}: Image is already a network URL.');
            continue;
          }

          // Extract filename (e.g., from "assets/products/product1.png" to "product1.png")
          final fileName = currentImagePath.split('/').last;
          
          if (fileName.isEmpty) {
            debugPrint('❌ Error skipping ${doc.id}: Invalid file name from path $currentImagePath.');
            continue;
          }

          debugPrint('⏳ Processing ${doc.id}: Fetching URL for $fileName...');
          
          // Get storage reference under "products/" folder
          final storageRef = storage.ref().child('products/$fileName');
          
          // Fetch download URL from Firebase Storage
          final downloadUrl = await storageRef.getDownloadURL();
          
          // Update Firestore document: replace "image" with "imageUrl"
          await doc.reference.update({
            'imageUrl': downloadUrl,
            'image': FieldValue.delete(), 
          });

          debugPrint('✅ Success: Updated ${doc.id} with URL: $downloadUrl');
          successCount++;
          
        } catch (e) {
          debugPrint('❌ Error processing product ${doc.id}: $e');
          errorCount++;
        }
      }

      debugPrint('🎉 Migration complete!');
      debugPrint('📊 Successfully updated: $successCount');
      debugPrint('⚠️ Errors encountered: $errorCount');
      
    } catch (e) {
      debugPrint('🚨 Failed to perform migration: $e');
    }
  }
}
