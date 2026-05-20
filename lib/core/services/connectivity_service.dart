import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// A singleton service that:
/// 1. Listens to [Connectivity] for network-interface changes.
/// 2. Validates REAL internet via a socket ping (avoids captive-portal false
///    positives that `connectivity_plus` alone cannot detect).
/// 3. Exposes a [Stream<bool>] and an [isOnline] getter.
class ConnectivityService {
  // ── Singleton ─────────────────────────────────────────────────────────────
  ConnectivityService._internal();
  static final ConnectivityService instance = ConnectivityService._internal();

  // ── Internals ─────────────────────────────────────────────────────────────
  final Connectivity _connectivity = Connectivity();
  final StreamController<bool> _controller =
      StreamController<bool>.broadcast();

  bool _isOnline = false;
  bool _initialized = false;

  // ── Public API ────────────────────────────────────────────────────────────
  bool get isOnline => _isOnline;
  Stream<bool> get onStatusChange => _controller.stream;

  /// Call once (in [main]) after Firebase is ready.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    // ① Initial check
    await _checkAndEmit();

    // ② Subscribe to interface-level changes, then re-verify with socket
    _connectivity.onConnectivityChanged.listen((_) => _checkAndEmit());
  }

  void dispose() {
    _controller.close();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Future<void> _checkAndEmit() async {
    final online = await _hasRealInternet();
    if (online != _isOnline) {
      _isOnline = online;
      _controller.add(_isOnline);
      debugPrint('[ConnectivityService] Status changed → ${_isOnline ? "ONLINE" : "OFFLINE"}');
    }
  }

  /// Checks actual internet reachability.
  /// On web we trust the browser's own stack (no raw sockets available).
  Future<bool> _hasRealInternet() async {
    if (kIsWeb) {
      // On web, check connectivity_plus result only
      final result = await _connectivity.checkConnectivity();
      return !result.contains(ConnectivityResult.none);
    }

    try {
      // Try to open a TCP socket to Google's DNS – fast and reliable
      final socket = await Socket.connect('8.8.8.8', 53,
          timeout: const Duration(seconds: 5));
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Manual trigger – called by the "Retry" button on the offline screen.
  Future<bool> checkNow() async {
    await _checkAndEmit();
    return _isOnline;
  }
}
