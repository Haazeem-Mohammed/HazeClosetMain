// Web stub — dart:io is not available on Flutter Web.
// share_plus on Web does not support attaching files, so we return null
// and the share falls back to text-only (which is handled in share_service.dart
// before this file is ever called — but the stub is required so the
// conditional import compiles cleanly).
import 'package:share_plus/share_plus.dart';

/// On Web, image attachment is not supported. Always returns null.
Future<XFile?> resolveImageFile({
  required String imageSource,
  required String productId,
}) async {
  return null; // Web: no file attachment, caller falls back to text-only share
}
