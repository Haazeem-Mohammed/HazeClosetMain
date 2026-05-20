import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/widgets.dart';
import '../../core/router.dart';
import '../../viewmodels/viewmodels.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  int _bannerIndex = 0;
  bool _isRefreshing = false;

  final PageController _bannerCtrl = PageController(
      initialPage:
          600); // Start at a high multiple of 6 (the number of banners)
  final ScrollController _scrollController = ScrollController();
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _startBannerAutoScroll();
  }

  void scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _startBannerAutoScroll() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_bannerCtrl.hasClients) {
        _bannerCtrl.animateToPage(
          (_bannerCtrl.page?.toInt() ?? 0) + 1,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      context.read<HomeViewModel>().fetchMoreProducts();
    }
  }

  final List<String> _banners = [
    'assets/banners/banner_1.jpg',
    'assets/banners/banner_2.jpg',
    'assets/banners/banner_3.jpg',
    'assets/banners/banner_4.jpg',
    'assets/banners/banner_5.jpg',
    'assets/banners/banner_6.jpg',
  ];

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Sports', 'icon': 'assets/icons/categories/sports.png'},
    {'name': 'Furniture', 'icon': 'assets/icons/categories/furniture.png'},
    {'name': 'Electronics', 'icon': 'assets/icons/categories/electronics.png'},
    {'name': 'Clothes', 'icon': 'assets/icons/categories/clothes.png'},
    {'name': 'Shoes', 'icon': 'assets/icons/categories/shoes.png'},
  ];

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good Morning,';
    } else if (hour < 17) {
      return 'Good Afternoon,';
    } else {
      return 'Good Evening,';
    }
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Consumer3<HomeViewModel, CartViewModel, ProfileViewModel>(
      builder: (_, homeVm, cartVm, profileVm, __) => Scaffold(
        backgroundColor: AppColors.lightGrey,
        body: Stack(
          children: [
            CustomScrollView(
              controller: _scrollController,
              physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics()),
              slivers: [
                CupertinoSliverRefreshControl(
                  onRefresh: () async {
                    if (mounted) setState(() => _isRefreshing = true);
                    try {
                      await Future.wait([
                        Future.delayed(
                            const Duration(seconds: 3)), // min display time
                        Future.wait([
                          context.read<HomeViewModel>().fetchData(),
                          context.read<CartViewModel>().loadCart(),
                          context.read<ProfileViewModel>().loadProfile(),
                          context.read<WishlistViewModel>().loadWishlist(),
                        ]),
                      ]);
                    } finally {
                      if (mounted) setState(() => _isRefreshing = false);
                    }
                  },
                  builder: (context, refreshState, pulledExtent,
                      refreshTriggerPullDistance, refreshIndicatorExtent) {
                    String text;
                    IconData icon;
                    if (refreshState.toString().contains('armed')) {
                      text = "Release to refresh";
                      icon = Icons.rocket_launch_rounded;
                    } else if (refreshState.toString().contains('refresh')) {
                      text = "Discovering new styles...";
                      icon = Icons.auto_awesome;
                    } else if (refreshState.toString().contains('done')) {
                      text = "Looking fresh!";
                      icon = Icons.check_circle_rounded;
                    } else {
                      text = "Pull down to refresh";
                      icon = Icons.arrow_downward_rounded;
                    }

                    final double opacity =
                        (pulledExtent / refreshTriggerPullDistance)
                            .clamp(0.0, 1.0);

                    return Container(
                      color: AppColors.primary,
                      height: pulledExtent,
                      alignment: Alignment.center,
                      child: ClipRect(
                        child: OverflowBox(
                          maxHeight: double.infinity,
                          child: Opacity(
                            opacity: opacity,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (refreshState
                                      .toString()
                                      .contains('refresh'))
                                    const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                          color: AppColors.accent,
                                          strokeWidth: 2.5),
                                    )
                                  else
                                    Icon(icon,
                                        color: AppColors.accent, size: 24),
                                  const SizedBox(height: 8),
                                  Text(text,
                                      style: AppTextStyles.small.copyWith(
                                          color: AppColors.white,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _HomeHeaderDelegate(
                    builder: (shrinkOffset) =>
                        _buildHeader(homeVm, cartVm, profileVm, shrinkOffset),
                    topPadding: topPadding,
                  ),
                ),
                SliverToBoxAdapter(child: _buildContent(homeVm, cartVm)),
              ],
            ),
            if (_isRefreshing)
              const Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: ModernCenterLoader(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(HomeViewModel homeVm, CartViewModel cartVm,
      ProfileViewModel profileVm, double shrinkOffset) {
    final maxShrink = 300.0;
    final shrinkFraction = (shrinkOffset / maxShrink).clamp(0.0, 1.0);
    final invFraction = 1.0 - shrinkFraction;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ClipPath(
            clipper: _HomeHeaderClipper(),
            child: Container(
              color: AppColors.primary,
              width: double.infinity,
              height: double.infinity,
              child: Stack(
                children: [
                  Positioned(
                    top: -80,
                    right: -60,
                    child: Container(
                      width: 250,
                      height: 250,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 60,
                    right: -100,
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 1. PINNED LOGO & CART
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/logo/HazeCloset.png',
                    height: 36,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(Icons.storefront,
                        color: AppColors.white, size: 36),
                  ),
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.shopping_bag_outlined,
                            color: AppColors.white, size: 28),
                        onPressed: () => context.push(AppRoutes.cart),
                      ),
                      if (cartVm.itemCount > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: const BoxDecoration(
                                color: AppColors.accent,
                                shape: BoxShape.circle),
                            child: Center(
                                child: Text('${cartVm.itemCount}',
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.black,
                                        fontWeight: FontWeight.bold))),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

// 2. FADING CONTENT
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  20, 76, 20, 0), // Removed restrictive bottom padding
              child: invFraction > 0
                  ? Opacity(
                      opacity: invFraction,
                      child: ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: invFraction,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_getGreeting(),
                                  style: AppTextStyles.whiteBody.copyWith(
                                      color: AppColors.white
                                          .withValues(alpha: 0.9),
                                      fontSize: 14)),
                              const SizedBox(height: 4),
                              Text(profileVm.fullName,
                                  style: AppTextStyles.whiteHeading
                                      .copyWith(fontSize: 24)),
                              const SizedBox(height: 6),
                              Text('Discover your perfect style today! ✨',
                                  style: AppTextStyles.whiteBody.copyWith(
                                      color: AppColors.accent,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500)),
                              const SizedBox(height: 24),
                              Text('Popular Categories',
                                  style: AppTextStyles.whiteHeading),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: _categories
                                    .map((cat) => GestureDetector(
                                          onTap: () => context.push(
                                              AppRoutes.subCategories,
                                              extra: cat['name']),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 56,
                                                height: 56,
                                                clipBehavior: Clip.antiAlias,
                                                decoration: const BoxDecoration(
                                                    color: AppColors.white,
                                                    shape: BoxShape.circle),
                                                child: Image.asset(
                                                  cat['icon'] as String,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      const Icon(
                                                    Icons.category,
                                                    color: AppColors.primary,
                                                    size: 28,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(cat['name'] as String,
                                                  style: AppTextStyles.small
                                                      .copyWith(
                                                          color:
                                                              AppColors.white)),
                                            ],
                                          ),
                                        ))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: -12,
          child: AppSearchBar(onChanged: homeVm.setSearch),
        ),
      ],
    );
  }

  Widget _buildContent(HomeViewModel homeVm, CartViewModel cartVm) {
    return Transform.translate(
      offset: const Offset(0, -28),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 64),
              _buildBanner(),
              const SizedBox(height: 18),
              SectionHeader(
                title: 'Popular Categories',
                actionText: 'View all',
                onAction: () => context.push(AppRoutes.viewAllProducts,
                    extra: 'Popular Categories'),
              ),
              const SizedBox(height: 16),
              if (homeVm.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: ModernCenterLoader()),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: homeVm.filteredProducts.length,
                  itemBuilder: (_, i) {
                    final p = homeVm.filteredProducts[i];
                    return ProductCard(
                      product: p,
                      onTap: () =>
                          context.push(AppRoutes.productDetail, extra: p),
                      onWishlistTap: () =>
                          context.read<WishlistViewModel>().toggleWishlist(p),
                      onAddTap: () => cartVm.addToCart(p),
                    );
                  },
                ),
              if (homeVm.isLoadingMore)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.primary)),
                        SizedBox(height: 8),
                        Text('Loading more products...',
                            style: TextStyle(color: AppColors.grey)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBanner() {
    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _bannerCtrl,
            onPageChanged: (i) =>
                setState(() => _bannerIndex = i % _banners.length),
            itemBuilder: (_, i) {
              final index = i % _banners.length;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    _banners[index],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.lightGrey,
                      child: const Center(
                        child:
                            Icon(Icons.image, size: 50, color: AppColors.grey),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _banners.length,
            (i) => Container(
              width: i == _bannerIndex ? 24 : 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color:
                    i == _bannerIndex ? AppColors.primary : AppColors.divider,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget Function(double shrinkOffset) builder;
  final double topPadding;

  _HomeHeaderDelegate({required this.builder, required this.topPadding});

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return builder(shrinkOffset);
  }

  @override
  double get maxExtent => topPadding + 360;

  @override
  double get minExtent => topPadding + 110;

  @override
  bool shouldRebuild(covariant _HomeHeaderDelegate oldDelegate) {
    return true;
  }
}

class _HomeHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 50);
    path.quadraticBezierTo(
        size.width * 0.5, size.height, size.width, size.height - 20);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
