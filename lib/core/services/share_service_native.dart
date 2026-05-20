// Native implementation (Android / iOS / Desktop)
// Uses dart:io File + path_provider + http to download and attach images.
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Resolves the product image to an [XFile] ready for share_plus attachment.
///
/// [imageSource] can be:
///  - A local asset path  (e.g. "assets/products/product 10.png")
///  - A remote HTTPS URL  (e.g. Firebase Storage URL)
///
/// Returns `null` on any failure so the caller falls back to text-only share.
Future<XFile?> resolveImageFile({
  required String imageSource,
  required String productId,
}) async {
  if (imageSource.isEmpty) return null;

  // ── Branch A: Local Flutter asset ───────────────────────────────────────
  if (!imageSource.startsWith('http')) {
    return _assetToTempFile(imageSource, productId);
  }

  // ── Branch B: Remote URL (Firebase Storage / any HTTPS) ─────────────────
  return _downloadToTempFile(imageSource, productId);
}

/// Loads a Flutter asset and writes it to a temp file.
Future<XFile?> _assetToTempFile(String assetPath, String productId) async {
  try {
    final ByteData data = await rootBundle.load(assetPath);
    final Uint8List bytes = data.buffer.asUint8List();

    final tempDir = await getTemporaryDirectory();
    final ext     = assetPath.toLowerCase().contains('.jpg') ? 'jpg' : 'png';
    final path    = '${tempDir.path}/hc_share_$productId.$ext';

    await File(path).writeAsBytes(bytes, flush: true);
    return XFile(path, mimeType: ext == 'jpg' ? 'image/jpeg' : 'image/png');
  } catch (e) {
    debugPrint('ShareService [native] _assetToTempFile error ($assetPath): $e');
    return null;
  }
}

/// Downloads a remote image URL and writes it to a temp file.
Future<XFile?> _downloadToTempFile(String url, String productId) async {
  try {
    final response = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      debugPrint(
          'ShareService [native] _downloadToTempFile: HTTP ${response.statusCode} for $url');
      return null;
    }

    final contentType = response.headers['content-type'] ?? '';
    final ext  = contentType.contains('png') ? 'png' : 'jpg';
    final mime = ext == 'png' ? 'image/png' : 'image/jpeg';

    final tempDir = await getTemporaryDirectory();
    final path    = '${tempDir.path}/hc_share_$productId.$ext';

    await File(path).writeAsBytes(response.bodyBytes, flush: true);
    return XFile(path, mimeType: mime);
  } catch (e) {
    debugPrint('ShareService [native] _downloadToTempFile error ($url): $e');
    return null;
  }
}
