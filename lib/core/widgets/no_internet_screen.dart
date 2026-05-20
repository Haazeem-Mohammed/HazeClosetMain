import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/connectivity_viewmodel.dart';
import '../constants/app_colors.dart';

/// A full-screen offline replacement that:
/// ① Renders a **shimmer product-grid skeleton** in the background — conveying
///    that real content *would* be here if the network were available.
/// ② Overlays a **frosted-glass card** with an animated Wi-Fi icon, title,
///    subtitle, and a pulsing Retry button — matching the AliExpress reference.
///
/// Slot: placed via [ConnectivityWrapper] as a [Positioned.fill] overlay.
class NoInternetScreen extends StatefulWidget {
  const NoInternetScreen({super.key});

  @override
  State<NoInternetScreen> createState() => _NoInternetScreenState();
}

class _NoInternetScreenState extends State<NoInternetScreen>
    with TickerProviderStateMixin {
  // ── Shimmer sweep animation ───────────────────────────────────────────────
  late final AnimationController _shimmerCtrl;
  late final Animation<double> _shimmerAnim;

  // ── Wi-Fi icon pulse ──────────────────────────────────────────────────────
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  // ── Icon gentle bob ───────────────────────────────────────────────────────
  late final AnimationController _bobCtrl;
  late final Animation<double> _bobAnim;

  // ── Card entrance ────────────────────────────────────────────────────────
  late final AnimationController _entryCtrl;
  late final Animation<double> _entryFade;
  late final Animation<Offset> _entrySlide;

  @override
  void initState() {
    super.initState();

    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _shimmerAnim = Tween<double>(begin: -2.0, end: 2.0).animate(
      CurvedAnimation(parent: _shimmerCtrl, curve: Curves.linear),
    );

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _pulseAnim = Tween<double>(begin: 0.85, end: 1.18).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _bobCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _bobAnim = Tween<double>(begin: -6, end: 6).animate(
      CurvedAnimation(parent: _bobCtrl, curve: Curves.easeInOut),
    );

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();

    _entryFade = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);

    _entrySlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    _pulseCtrl.dispose();
    _bobCtrl.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ConnectivityViewModel>();
    return Material(
      color: const Color(0xFFF3F5F8),
      child: Stack(
        children: [
          // ── ① Shimmer skeleton of the product grid ─────────────────────
          _buildShimmerGrid(),

          // ── ② Top app-bar skeleton ──────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _SkeletonAppBar(shimmer: _shimmerAnim),
          ),

          // ── ③ Offline card overlay (centered) ──────────────────────────
          Center(
            child: FadeTransition(
              opacity: _entryFade,
              child: SlideTransition(
                position: _entrySlide,
                child: _buildOfflineCard(context, vm),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Shimmer product grid ──────────────────────────────────────────────────

  Widget _buildShimmerGrid() {
    // Simulate a two-column product grid + a banner + a search bar
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Spacer for the top bar
          const SizedBox(height: 180),
          // Banner skeleton
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: _Shimmer(
              shimmer: _shimmerAnim,
              child: _SkeletonBox(height: 160, borderRadius: 16),
            ),
          ),
          const SizedBox(height: 12),
          // Section title skeleton
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: _Shimmer(
              shimmer: _shimmerAnim,
              child: _SkeletonBox(height: 18, width: 140, borderRadius: 8),
            ),
          ),
          const SizedBox(height: 12),
          // 2-column grid of product cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.75,
              ),
              itemCount: 6,
              itemBuilder: (_, __) => _Shimmer(
                shimmer: _shimmerAnim,
                child: _SkeletonProductCard(),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ── Offline card ──────────────────────────────────────────────────────────

  Widget _buildOfflineCard(BuildContext context, ConnectivityViewModel vm) {
    final size = MediaQuery.of(context).size;
    return Container(
      width: math.min(size.width - 48, 360),
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0857A0).withValues(alpha: 0.12),
            blurRadius: 40,
            spreadRadius: 0,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Animated icon ────────────────────────────────────────────
          _buildAnimatedIcon(),
          const SizedBox(height: 22),

          // ── Title ────────────────────────────────────────────────────
          const Text(
            'No Internet Connection',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
              letterSpacing: -0.3,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),

          // ── Subtitle ─────────────────────────────────────────────────
          const Text(
            'Products cannot be loaded while\nyou\'re offline. Please check your\nWi-Fi or mobile data.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: Color(0xFF757575),
              height: 1.6,
            ),
          ),
          const SizedBox(height: 28),

          // ── Retry button or checking indicator ───────────────────────
          vm.isChecking ? _buildCheckingIndicator() : _buildRetryButton(vm),
          const SizedBox(height: 20),

          // ── Auto-detect hint ─────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.autorenew_rounded,
                  size: 13, color: Colors.grey.shade400),
              const SizedBox(width: 5),
              Text(
                'Reconnects automatically',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedIcon() {
    return SizedBox(
      width: 110,
      height: 110,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pulsing ring
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, __) => Transform.scale(
              scale: _pulseAnim.value,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary
                      .withValues(alpha: 0.09 * (1.18 - _pulseAnim.value + 0.4)),
                ),
              ),
            ),
          ),
          // Inner circle
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.10),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  blurRadius: 20,
                  spreadRadius: 0,
                ),
              ],
            ),
          ),
          // Bouncing Wi-Fi icon
          AnimatedBuilder(
            animation: _bobAnim,
            builder: (_, child) => Transform.translate(
              offset: Offset(0, _bobAnim.value),
              child: child,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.wifi_off_rounded,
                  size: 38,
                  color: AppColors.primary,
                ),
                // Red ✕ badge
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE53935),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 11, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRetryButton(ConnectivityViewModel vm) {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: vm.retry,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0857A0), Color(0xFF1B7AC2)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(50),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.32),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.refresh_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Text(
                'Try Again',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15.5,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckingIndicator() {
    return Column(
      children: [
        SizedBox(
          width: 30,
          height: 30,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Checking connection…',
          style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
        ),
      ],
    );
  }
}

// ─── Shimmer helper ────────────────────────────────────────────────────────────

class _Shimmer extends StatelessWidget {
  final Widget child;
  final Animation<double> shimmer;

  const _Shimmer({required this.child, required this.shimmer});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shimmer,
      builder: (_, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: const [
              Color(0xFFEAEDF0),
              Color(0xFFF5F6F8),
              Color(0xFFCDD2D8),
              Color(0xFFF5F6F8),
              Color(0xFFEAEDF0),
            ],
            stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
            transform: _SlidingGradientTransform(slidePercent: shimmer.value),
          ).createShader(bounds),
          child: child!,
        );
      },
      child: child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  final double slidePercent;
  const _SlidingGradientTransform({required this.slidePercent});

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slidePercent, 0.0, 0.0);
  }
}

// ─── Skeleton boxes ───────────────────────────────────────────────────────────

class _SkeletonBox extends StatelessWidget {
  final double height;
  final double? width;
  final double borderRadius;

  const _SkeletonBox({
    required this.height,
    this.width,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE0E4EA),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

class _SkeletonProductCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image placeholder
          Expanded(
            flex: 6,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFE0E4EA),
                borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
              ),
            ),
          ),
          // Text placeholders
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SkeletonBox(height: 12, width: 100, borderRadius: 4),
                  const SizedBox(height: 6),
                  _SkeletonBox(height: 10, width: 70, borderRadius: 4),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _SkeletonBox(height: 14, width: 64, borderRadius: 4),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0E4EA),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Top app-bar skeleton ──────────────────────────────────────────────────────

class _SkeletonAppBar extends StatelessWidget {
  final Animation<double> shimmer;
  const _SkeletonAppBar({required this.shimmer});

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Container(
      color: AppColors.primary,
      padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Shimmer(
                shimmer: shimmer,
                child: Container(
                  width: 120,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              _Shimmer(
                shimmer: shimmer,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Shimmer(
            shimmer: shimmer,
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
