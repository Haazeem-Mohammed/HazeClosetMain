import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'models/product_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    final prodsSnapshot =
        await FirebaseFirestore.instance.collection('products').limit(5).get();
    debugPrint("Fetched ${prodsSnapshot.docs.length} products");
    for (var doc in prodsSnapshot.docs) {
      try {
        final data = doc.data();
        debugPrint("Parsing doc ID: ${doc.id}");
        final product = ProductModel.fromJson(data, doc.id);
        debugPrint("Parsed product successfully: ${product.name}");
      } catch (e, stack) {
        debugPrint("Error parsing product ${doc.id}: $e");
        debugPrint(stack.toString());
      }
    }
  } catch (e) {
    debugPrint('Failed init: $e');
  }
}
