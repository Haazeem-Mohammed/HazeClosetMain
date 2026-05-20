import 'dart:async';
import 'package:flutter/material.dart';
import '../core/services/connectivity_service.dart';

/// A [ChangeNotifier] that wraps [ConnectivityService] so the entire widget
/// tree can react to online/offline changes via [Provider] / [Consumer].
class ConnectivityViewModel extends ChangeNotifier {
  final ConnectivityService _service = ConnectivityService.instance;
  StreamSubscription<bool>? _sub;

  bool _isOnline;
  bool _isChecking = false;

  ConnectivityViewModel() : _isOnline = ConnectivityService.instance.isOnline {
    _sub = _service.onStatusChange.listen((online) {
      _isOnline = online;
      _isChecking = false;
      notifyListeners();
    });
  }

  bool get isOnline => _isOnline;
  bool get isChecking => _isChecking;

  /// Called by the "Retry" button on the offline screen.
  Future<void> retry() async {
    _isChecking = true;
    notifyListeners();
    await _service.checkNow();
    // The stream listener above updates [_isOnline] and clears [_isChecking].
    // Add a safety net in case the status didn't change (still offline).
    await Future.delayed(const Duration(milliseconds: 500));
    _isChecking = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
