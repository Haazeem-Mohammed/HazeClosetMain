import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/connectivity_viewmodel.dart';
import '../../viewmodels/viewmodels.dart';
import '../services/connectivity_service.dart';
import 'no_internet_screen.dart';

/// Wraps the entire app shell to:
/// 1. Show [NoInternetScreen] overlay when the device goes offline.
/// 2. Display a "Back Online" animated banner on reconnection.
/// 3. Force-refresh all data ViewModels from the Firestore *network*
///    (not from local persistence cache) when connectivity is restored.
///
/// Placed inside [MaterialApp.router]'s `builder` callback (see main.dart).
class ConnectivityWrapper extends StatefulWidget {
  final Widget child;
  const ConnectivityWrapper({super.key, required this.child});

  @override
  State<ConnectivityWrapper> createState() => _ConnectivityWrapperState();
}

class _ConnectivityWrapperState extends State<ConnectivityWrapper>
    with SingleTickerProviderStateMixin {
  // ── Service stream ────────────────────────────────────────────────────────
  StreamSubscription<bool>? _statusSub;

  // ── "Back Online" banner animation ────────────────────────────────────────
  late final AnimationController _bannerCtrl;
  late final Animation<Offset> _bannerSlide;
  bool _showBanner = false;
  Timer? _bannerTimer;

  // ── State tracking ────────────────────────────────────────────────────────
  bool _wasOffline = false;

  @override
  void initState() {
    super.initState();

    // Slide-down banner for "Back Online"
    _bannerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _bannerSlide = Tween<Offset>(
      begin: const Offset(0, -1.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _bannerCtrl, curve: Curves.easeOutBack));

    // Listen directly to the service stream so we react outside build()
    _statusSub = ConnectivityService.instance.onStatusChange.listen(_onStatusChange);

    // Sync initial state
    _wasOffline = !ConnectivityService.instance.isOnline;
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    _bannerTimer?.cancel();
    _bannerCtrl.dispose();
    super.dispose();
  }

  // ── Connectivity change handler ───────────────────────────────────────────

  void _onStatusChange(bool isOnline) {
    if (!mounted) return;

    if (isOnline && _wasOffline) {
      // ① Show "Back Online" banner
      _triggerBanner();
      // ② Force-refresh all data ViewModels from the network (bypasses cache)
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAll());
    }

    _wasOffline = !isOnline;
  }

  void _triggerBanner() {
    if (!mounted) return;
    setState(() => _showBanner = true);
    _bannerCtrl.forward(from: 0);

    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      _bannerCtrl.reverse().then((_) {
        if (mounted) setState(() => _showBanner = false);
      });
    });
  }

  /// Re-fetch all product/store/user data **from the network** now that we
  /// are back online, guaranteeing live data instead of Firestore cache.
  void _refreshAll() {
    if (!mounted) return;
    try {
      context.read<HomeViewModel>().fetchData(forceNetwork: true);
    } catch (_) {}
    try {
      context.read<StoreViewModel>().fetchData(forceNetwork: true);
    } catch (_) {}
    try {
      context.read<WishlistViewModel>().loadWishlist();
    } catch (_) {}
    try {
      context.read<CartViewModel>().loadCart();
    } catch (_) {}
    try {
      context.read<ProfileViewModel>().loadProfile();
    } catch (_) {}
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isOnline = context.select<ConnectivityViewModel, bool>((vm) => vm.isOnline);

    return Stack(
      children: [
        // ① The actual app shell — always in the tree to preserve state
        widget.child,

        // ② Offline overlay — full-screen, blocks all interaction
        if (!isOnline) const Positioned.fill(child: NoInternetScreen()),

        // ③ "Back Online" slide-down banner — topmost
        if (_showBanner)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _BackOnlineBanner(animation: _bannerSlide),
          ),
      ],
    );
  }
}

// ─── "Back Online" animated banner ────────────────────────────────────────────
class _BackOnlineBanner extends StatelessWidget {
  final Animation<Offset> animation;
  const _BackOnlineBanner({required this.animation});

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: animation,
      child: SafeArea(
        bottom: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1B8A4E),        // rich green
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1B8A4E).withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wifi_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Back Online!',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        letterSpacing: 0.2,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Products are refreshing with live data…',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.check_circle_rounded,
                  color: Colors.white, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
