import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/product_model.dart';

// dart:io is not available on Flutter Web — import conditionally.
import 'share_service_native.dart'
    if (dart.library.html) 'share_service_web.dart' as platform;

/// Handles all share-related functionality for HazeCloset.
///
/// Supported image sources:
///  - Local Flutter assets  (e.g. "assets/products/product 10.png")
///  - Remote HTTPS URLs     (e.g. Firebase Storage download URLs)
///
/// The shared message includes:
///  • Full product details fetched from Firestore (name, brand, price,
///    discount, category, description)
///  • hazecloset://product?id={id}  — opens app directly if installed
///  • Google Drive APK download link — for users without the app
class ShareService {
  // ─── Constants ─────────────────────────────────────────────────────────────
  /// Replace this with your actual Google Drive APK share link.
  static const String _apkDownloadLink =
      'https://drive.google.com/drive/folders/1paonHs6TbE09BlT4LrJcODaFFj8PERAN';

  // ─── Public API ────────────────────────────────────────────────────────────

  /// Shares [product] with its actual image and a fully detailed message.
  ///
  /// Flow:
  ///  1. Show a "Preparing share…" loading snackbar.
  ///  2. Resolve the product image — load from asset OR download from URL.
  ///     On Web, image attachment is skipped (share_plus limitation on Web).
  ///  3. Build a rich share message with ALL real product details.
  ///  4. Call SharePlus with file + text (or text-only on Web/failure).
  static Future<void> shareProduct({
    required BuildContext context,
    required ProductModel product,
  }) async {
    final shareText = _buildShareText(product);
    final subject   = '🛍️ Check out ${product.name} on HazeCloset!';

    // Capture messenger reference BEFORE any await (avoids async-gap lint)
    final messenger = ScaffoldMessenger.of(context);

    // Show loading snackbar
    messenger.showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            SizedBox(width: 12),
            Text('Preparing share…'),
          ],
        ),
        duration: Duration(seconds: 15),
        backgroundColor: Color(0xFF1A1A1A),
      ),
    );

    try {
      // On Flutter Web, dart:io File / path_provider are not available.
      // We gracefully fall back to text-only share on Web.
      if (kIsWeb) {
        messenger.hideCurrentSnackBar();
        await SharePlus.instance.share(
          ShareParams(text: shareText, subject: subject),
        );
        return;
      }

      // Native platforms: attach the actual product image
      final XFile? xFile = await platform.resolveImageFile(
        imageSource: product.image,
        productId:   product.id,
      );

      messenger.hideCurrentSnackBar();

      if (xFile != null) {
        await SharePlus.instance.share(
          ShareParams(
            files:   [xFile],
            text:    shareText,
            subject: subject,
          ),
        );
      } else {
        // Image could not be resolved → text-only share
        await SharePlus.instance.share(
          ShareParams(text: shareText, subject: subject),
        );
      }
    } catch (e) {
      messenger.hideCurrentSnackBar();
      debugPrint('ShareService.shareProduct error: $e');
      // Always share at least the text so the user is never left with nothing
      try {
        await SharePlus.instance.share(
          ShareParams(text: shareText, subject: subject),
        );
      } catch (_) {}
    }
  }

  // ─── Private Helpers ───────────────────────────────────────────────────────

  /// Builds a rich share message containing ALL real product details.
  static String _buildShareText(ProductModel product) {
    // Format price — integer when whole number, 2 decimals otherwise
    final price = product.price % 1 == 0
        ? product.price.toInt().toString()
        : product.price.toStringAsFixed(2);

    // Format original price + discount badge (only when a discount exists)
    final String discountLine;
    if (product.originalPrice != null && product.discountPercent != null) {
      final original = product.originalPrice! % 1 == 0
          ? product.originalPrice!.toInt().toString()
          : product.originalPrice!.toStringAsFixed(2);
      discountLine =
          '💰 Original Price: Rs.$original  →  Now: Rs.$price  '
          '(${product.discountPercent}% OFF 🔥)\n';
    } else {
      discountLine = '💰 Price: Rs.$price\n';
    }

    // Stock status
    final stockLine = product.inStock ? '✅ In Stock' : '❌ Out of Stock';

    // Description (trim long descriptions)
    final rawDesc   = (product.description ?? '').trim();
    final shortDesc = rawDesc.length > 150
        ? '${rawDesc.substring(0, 150)}…'
        : rawDesc;
    final descLine  = shortDesc.isNotEmpty ? '\n📝 $shortDesc\n' : '';

    // Category + Brand
    final metaLine =
        '🏷️ Category: ${product.category}  |  Brand: ${product.brand}';

    return '🛍️ Hey! Check out this on HazeCloset!\n'
        '\n'
        '👗 ${product.name}\n'
        '$metaLine\n'
        '$stockLine\n'
        '$discountLine'
        '$descLine'
        '─────────────────────────\n'
        '📲 Open in App (if installed):\n'
        'https://hazecloset-a1406.web.app/product?id=${product.id}\n'
        '\n'
        '📥 Don\'t have the app? Download HazeCloset APK:\n'
        '$_apkDownloadLink\n'
        '\n'
        'my web app link - https://hazecloset-a1406.web.app';
  }
}
