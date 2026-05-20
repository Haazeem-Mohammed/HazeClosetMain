import '../../core/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/router.dart';
import '../../core/services/product_service.dart';
import '../../models/product_model.dart';
import '../../viewmodels/viewmodels.dart';
import '../../viewmodels/currency_viewmodel.dart';

/// ProductListScreen
/// ─────────────────────────────────────────────────────────────────────────
/// Uses [StreamBuilder] to display real-time products from the Firestore
/// "products" collection. Images are loaded from Firebase Storage HTTPS URLs
/// stored in each product document's `image` / `images` fields.
///
/// Features:
///  • Real-time stream (auto-updates when Firestore changes)
///  • Category filter chip row
///  • Inline search bar
///  • Sort options (default / price low-high / price high-low)
///  • Add-to-cart & wishlist toggle
///  • Tapping a product opens [ProductDetailScreen]
class ProductListScreen extends StatefulWidget {
  /// Pre-selected category (optional). Pass from another screen to
  /// automatically filter when navigating deep.
  final String? initialCategory;

  const ProductListScreen({super.key, this.initialCategory});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  _SortOption _sortOption = _SortOption.defaultSort;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null && widget.initialCategory!.isNotEmpty) {
      _selectedCategory = widget.initialCategory!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  List<ProductModel> _applyFilters(List<ProductModel> all) {
    var filtered = all;

    // Category filter
    if (_selectedCategory != 'All') {
      filtered =
          filtered.where((p) => p.category == _selectedCategory).toList();
    }

    // Search filter (name, brand, description)
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      filtered = filtered
          .where((p) =>
              p.name.toLowerCase().contains(q) ||
              p.brand.toLowerCase().contains(q) ||
              (p.description?.toLowerCase().contains(q) ?? false))
          .toList();
    }

    // Sort
    final list = List<ProductModel>.from(filtered);
    switch (_sortOption) {
      case _SortOption.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case _SortOption.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case _SortOption.defaultSort:
        break;
    }
    return list;
  }

  Set<String> _extractCategories(List<ProductModel> products) {
    final cats = products.map((p) => p.category).toSet();
    return cats;
  }

  @override
  Widget build(BuildContext context) {
    final cVm = context.watch<CurrencyViewModel>();

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: _buildAppBar(context),
      body: StreamBuilder<List<ProductModel>>(
        stream: ProductService.watchAll(),
        builder: (context, snapshot) {
          // ── Loading state ──────────────────────────────────────────────
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingGrid();
          }

          // ── Error state ────────────────────────────────────────────────
          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString());
          }

          final allProducts = snapshot.data ?? [];

          // ── Empty Firestore collection ─────────────────────────────────
          if (allProducts.isEmpty) {
            return _buildEmptyState('No products found in store.');
          }

          final categories = _extractCategories(allProducts);
          final filtered = _applyFilters(allProducts);

          return Column(
            children: [
              // Search bar
              _buildSearchBar(),
              // Category chips + sort icon
              _buildFilterRow(categories),
              // Results count
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Text('${filtered.length} products',
                        style: AppTextStyles.small.copyWith(
                            color: AppColors.textLight,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              // Product grid — with real-time Firebase Storage images
              Expanded(
                child: filtered.isEmpty
                    ? _buildEmptyState('No products match your filter.')
                    : _buildProductGrid(context, filtered, cVm),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── AppBar ────────────────────────────────────────────────────────────────
  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.black),
        onPressed: () => context.pop(),
      ),
      title: Text('All Products', style: AppTextStyles.heading3),
      actions: [
        Consumer<CartViewModel>(
          builder: (_, cartVm, __) => Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_bag_outlined,
                    color: AppColors.textDark, size: 26),
                onPressed: () => context.push(AppRoutes.cart),
              ),
              if (cartVm.itemCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(
                        color: AppColors.accent, shape: BoxShape.circle),
                    child: Center(
                      child: Text('${cartVm.itemCount}',
                          style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.black,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ── Search bar ────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.lightGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: 'Search products…',
            hintStyle: AppTextStyles.bodyLight,
            prefixIcon:
                const Icon(Icons.search, color: AppColors.grey, size: 20),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear,
                        color: AppColors.grey, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          ),
        ),
      ),
    );
  }

  // ── Filter row (categories + sort) ────────────────────────────────────────
  Widget _buildFilterRow(Set<String> categories) {
    final all = ['All', ...categories.toList()..sort()];
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: all.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = all[i];
                final isSelected = _selectedCategory == cat;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color:
                          isSelected ? AppColors.primary : AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      cat,
                      style: AppTextStyles.small.copyWith(
                        color:
                            isSelected ? AppColors.white : AppColors.textLight,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Sort icon
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: PopupMenuButton<_SortOption>(
              icon: const Icon(Icons.tune, color: AppColors.textDark, size: 22),
              tooltip: 'Sort',
              onSelected: (opt) => setState(() => _sortOption = opt),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _SortOption.defaultSort,
                  child: _SortRow(
                      'Default', _sortOption == _SortOption.defaultSort),
                ),
                PopupMenuItem(
                  value: _SortOption.priceLow,
                  child: _SortRow(
                      'Price: Low → High', _sortOption == _SortOption.priceLow),
                ),
                PopupMenuItem(
                  value: _SortOption.priceHigh,
                  child: _SortRow('Price: High → Low',
                      _sortOption == _SortOption.priceHigh),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Product grid ──────────────────────────────────────────────────────────
  Widget _buildProductGrid(BuildContext context, List<ProductModel> products,
      CurrencyViewModel cVm) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: products.length,
      itemBuilder: (_, i) => _ProductCard(product: products[i], cVm: cVm),
    );
  }

  // ── Loading skeleton grid ─────────────────────────────────────────────────
  Widget _buildLoadingGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: 8,
      itemBuilder: (_, __) => _SkeletonCard(),
    );
  }

  // ── Error state ───────────────────────────────────────────────────────────
  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_outlined,
                size: 72, color: AppColors.grey),
            const SizedBox(height: 16),
            Text('Failed to load products',
                style: AppTextStyles.heading3, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message,
                style: AppTextStyles.small.copyWith(color: AppColors.textLight),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  // ── Empty state ───────────────────────────────────────────────────────────
  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.inventory_2_outlined,
              size: 72, color: AppColors.grey),
          const SizedBox(height: 16),
          Text(message,
              style: AppTextStyles.bodyLight, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ─── Product Card ──────────────────────────────────────────────────────────
/// Standalone card that renders a [ProductModel].
/// Images are loaded from Firebase Storage HTTPS URLs via [CachedNetworkImage].
class _ProductCard extends StatelessWidget {
  final ProductModel product;
  final CurrencyViewModel cVm;
  const _ProductCard({required this.product, required this.cVm});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.productDetail, extra: product),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Product image (Firebase Storage URL) ──────────────────
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(16)),
                    child: _buildImage(),
                  ),
                  // Wishlist toggle
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Consumer<WishlistViewModel>(
                      builder: (_, wishVm, __) {
                        final wishlisted = wishVm.isWishlisted(product.id);
                        return GestureDetector(
                          onTap: () => wishVm.toggleWishlist(product),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 6,
                                )
                              ],
                            ),
                            child: Icon(
                              wishlisted
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              size: 16,
                              color: wishlisted ? Colors.red : AppColors.grey,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  // Discount badge
                  if (product.discountPercent != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE53935),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '-${product.discountPercent}%',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // ── Product info ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Brand row
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          product.brand,
                          style: AppTextStyles.small
                              .copyWith(color: AppColors.textLight),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (product.isVerified) ...[
                        const SizedBox(width: 3),
                        const Icon(Icons.verified,
                            color: AppColors.primary, size: 11),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  // Product name
                  Text(
                    product.name,
                    style: AppTextStyles.body
                        .copyWith(fontWeight: FontWeight.w600, fontSize: 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // Price row + Add-to-cart button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cVm.formatPrice(product.price),
                            style: AppTextStyles.price.copyWith(fontSize: 13),
                          ),
                          if (product.originalPrice != null)
                            Text(
                              cVm.formatPrice(product.originalPrice!),
                              style: AppTextStyles.small.copyWith(
                                decoration: TextDecoration.lineThrough,
                                color: AppColors.grey,
                              ),
                            ),
                        ],
                      ),
                      Consumer<CartViewModel>(
                        builder: (_, cartVm, __) => GestureDetector(
                          onTap: () {
                            cartVm.addToCart(product);
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${product.name} added to cart',
                                    style:
                                        const TextStyle(color: Colors.white)),
                                backgroundColor: AppColors.primary,
                                duration: const Duration(seconds: 2),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            );
                          },
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.add,
                                color: AppColors.white, size: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Renders the product image from a Firebase Storage HTTPS URL,
  /// or falls back to an asset path.
  Widget _buildImage() {
    final String url =
        (product.images.isNotEmpty) ? product.images.first : product.image;

    return AppNetworkImage(
      url.isNotEmpty ? url : 'https://via.placeholder.com/150',
      fit: BoxFit.cover,
    );
  }
}

// ─── Skeleton loader card ──────────────────────────────────────────────────
class _SkeletonCard extends StatefulWidget {
  @override
  State<_SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<_SkeletonCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.lightGrey,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bar(width: 60, height: 10),
                  const SizedBox(height: 6),
                  _Bar(width: double.infinity, height: 12),
                  const SizedBox(height: 4),
                  _Bar(width: 80, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double width;
  final double height;
  const _Bar({required this.width, required this.height});

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          color: AppColors.divider,
          borderRadius: BorderRadius.circular(4),
        ),
      );
}

// ─── Sort option enum ──────────────────────────────────────────────────────
enum _SortOption { defaultSort, priceLow, priceHigh }

// ─── Helper widget for sort popup ─────────────────────────────────────────
class _SortRow extends StatelessWidget {
  final String label;
  final bool selected;
  const _SortRow(this.label, this.selected);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: selected ? AppColors.primary : AppColors.grey,
          size: 18,
        ),
        const SizedBox(width: 8),
        Text(label,
            style: TextStyle(
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? AppColors.primary : AppColors.textDark)),
      ],
    );
  }
}
