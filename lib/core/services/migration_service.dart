import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class MigrationService {
  /// Migrates local asset paths in Firestore to Firebase Storage complete URLs.
  static Future<void> migrateProductImageUrls() async {
    try {
      debugPrint('Starting image URL migration...');
      
      // 1. Get a reference to the products collection
      final CollectionReference productsCollection = 
          FirebaseFirestore.instance.collection('products');
      
      // 2. Fetch all documents in the collection
      final QuerySnapshot snapshot = await productsCollection.get();
      
      debugPrint('Found ${snapshot.docs.length} products to process.');
      
      int successCount = 0;
      int errorCount = 0;

      // 3. Iterate through each document sequentially to avoid rate-limiting
      for (var doc in snapshot.docs) {
        final String docId = doc.id;
        final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        
        try {
          final String? localImagePath = data['image'] as String?;
          
          // Check for null or empty values
          if (localImagePath == null || localImagePath.isEmpty) {
            debugPrint('⚠️ Skipping $docId: No "image" path found.');
            continue;
          }

          // Optional: skip if it already has an HTTP URL
          if (localImagePath.startsWith('http')) {
             debugPrint('⏭️ Skipping $docId: "image" is already a URL.');
             continue;
          }

          // 4. Extract the file name (e.g., "product 31.png" from "assets/products/product 31.png")
          final String fileName = localImagePath.split('/').last;
          
          if (fileName.isEmpty) {
            debugPrint('⚠️ Skipping $docId: Could not parse filename from "$localImagePath"');
            continue;
          }

          // 5. Create storage reference pointing to products/<filename>
          final Reference storageRef = 
              FirebaseStorage.instance.ref().child('products/$fileName');
          
          // 6. Get the download URL
          final String downloadUrl = await storageRef.getDownloadURL();
          
          // 7. Update the same document with the new URL directly in the 'image' field.
          await productsCollection.doc(docId).update({
            'image': downloadUrl,
          });
          
          successCount++;
          debugPrint('✅ Successfully updated $docId -> $fileName');
          
        } on FirebaseException catch (e) {
          errorCount++;
          if (e.code == 'object-not-found') {
            debugPrint('❌ Error on $docId: File not found in Storage for path "${data['image']}"');
          } else {
            debugPrint('❌ Firebase Error on $docId: ${e.message}');
          }
        } catch (e) {
          errorCount++;
          debugPrint('❌ Unexpected error updating document $docId: $e');
        }
      }
      
      debugPrint('======= Migration complete! =======');
      debugPrint('✅ Successfully updated: $successCount');
      debugPrint('❌ Errors encountered: $errorCount');
      debugPrint('====================================');
      
    } catch (e) {
      debugPrint('🚨 A critical error occurred fetching the collection: $e');
    }
  }
}
