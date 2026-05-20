import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/widgets.dart';
import '../../core/router.dart';
import '../../viewmodels/viewmodels.dart';
import '../../models/product_model.dart';

// ─── Store Screen ─────────────────────────────────────────────────
class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<StoreViewModel, CartViewModel>(
      builder: (_, vm, cartVm, __) => Scaffold(
        backgroundColor: AppColors.white,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            CupertinoSliverRefreshControl(
              onRefresh: () => vm.fetchData(),
              builder: (context, refreshState, pulledExtent,
                  refreshTriggerPullDistance, refreshIndicatorExtent) {
                return const SizedBox.shrink();
              },
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _StoreHeaderDelegate(
                child: _buildHeader(context, vm, cartVm),
                topPadding: MediaQuery.of(context).padding.top,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: 'Brands',
                      actionText: 'View all',
                      onAction: () => context.push(AppRoutes.brand),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 64,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: vm.filteredBrands.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) => GestureDetector(
                          onTap: () => context.push(AppRoutes.brandProducts,
                              extra: vm.filteredBrands[i].name),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.divider),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(children: [
                              Text(vm.filteredBrands[i].name.substring(0, 1),
                                  style: AppTextStyles.heading4
                                      .copyWith(fontStyle: FontStyle.italic)),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(children: [
                                    Text(vm.filteredBrands[i].name,
                                        style: AppTextStyles.body.copyWith(
                                            fontWeight: FontWeight.bold)),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.verified,
                                        color: AppColors.primary, size: 14),
                                  ]),
                                  Text(
                                      '${vm.filteredBrands[i].productCount} products',
                                      style: AppTextStyles.small),
                                ],
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildCategoryTabs(vm),
                    const SizedBox(height: 16),
                    SectionHeader(
                      title: 'Popular Categories',
                      actionText: 'View all',
                      onAction: () => context.push(AppRoutes.viewAllProducts,
                          extra: vm.selectedCategory),
                    ),
                    const SizedBox(height: 12),
                    if (vm.isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 60),
                        child: Center(child: ModernCenterLoader()),
                      )
                    else
                      vm.selectedCategoryProducts.isEmpty
                          ? Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.divider.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Center(
                                child: Text(
                                  'No products found for ${vm.selectedCategory}',
                                  style: AppTextStyles.body,
                                ),
                              ),
                            )
                          : GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.75,
                              ),
                              itemCount: vm.selectedCategoryProducts.length,
                              itemBuilder: (_, i) {
                                final p = vm.selectedCategoryProducts[i];
                                return ProductCard(
                                  product: p,
                                  onTap: () => context
                                      .push(AppRoutes.productDetail, extra: p),
                                  onWishlistTap: () => context
                                      .read<WishlistViewModel>()
                                      .toggleWishlist(p),
                                  onAddTap: () => cartVm.addToCart(p),
                                );
                              },
                            ),
                    const SizedBox(height: 16),
                    ...vm.filteredBrands
                        .map((brand) => _BrandCard(brand: brand)),
                    const SizedBox(height: 16),
                    SectionHeader(
                      title: 'You might like',
                      actionText: 'View all',
                      onAction: () => context.push(AppRoutes.viewAllProducts,
                          extra: 'You might like'),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.75,
                      ),
                      itemCount:
                          vm.allProducts.length > 4 ? 4 : vm.allProducts.length,
                      itemBuilder: (_, i) {
                        final p = vm.allProducts[i];
                        return ProductCard(
                          product: p,
                          onTap: () =>
                              context.push(AppRoutes.productDetail, extra: p),
                          onWishlistTap: () => context
                              .read<WishlistViewModel>()
                              .toggleWishlist(p),
                          onAddTap: () => cartVm.addToCart(p),
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
      BuildContext context, StoreViewModel vm, CartViewModel cartVm) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipPath(
          clipper: _StoreHeaderClipper(),
          child: Container(
            color: AppColors.primary,
            width: double.infinity,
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
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Store', style: AppTextStyles.whiteHeading),
                        Stack(children: [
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
                        ]),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: -12,
          child: AppSearchBar(hint: 'Search in Store', onChanged: vm.setSearch),
        ),
      ],
    );
  }

  Widget _buildCategoryTabs(StoreViewModel vm) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: vm.categories
            .map((cat) => GestureDetector(
                  onTap: () => vm.selectCategory(cat),
                  child: Container(
                    margin: const EdgeInsets.only(right: 16),
                    padding: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                        color: vm.selectedCategory == cat
                            ? AppColors.primary
                            : Colors.transparent,
                        width: 2,
                      )),
                    ),
                    child: Text(cat,
                        style: AppTextStyles.body.copyWith(
                          color: vm.selectedCategory == cat
                              ? AppColors.primary
                              : AppColors.textLight,
                          fontWeight: vm.selectedCategory == cat
                              ? FontWeight.bold
                              : FontWeight.normal,
                        )),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _BrandCard extends StatelessWidget {
  final BrandModel brand;
  const _BrandCard({required this.brand});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(brand.name.substring(0, 1),
                style: AppTextStyles.heading4
                    .copyWith(fontStyle: FontStyle.italic)),
            const SizedBox(width: 8),
            Text(brand.name,
                style:
                    AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(width: 4),
            const Icon(Icons.verified, color: AppColors.primary, size: 14),
            const SizedBox(width: 8),
            Text('${brand.productCount} products', style: AppTextStyles.small),
          ]),
          const SizedBox(height: 12),
          Row(
            children: (() {
              final brandProds = context
                  .read<StoreViewModel>()
                  .allProducts
                  .where((p) => p.brand == brand.name)
                  .toList();
              final list = brandProds.isNotEmpty
                  ? brandProds
                  : context.read<StoreViewModel>().allProducts;
              return list;
            })()
                .take(3)
                .toList()
                .asMap()
                .entries
                .map((entry) {
              final p = entry.value;
              return Expanded(
                child: Container(
                  height: 80,
                  margin: EdgeInsets.only(right: entry.key < 2 ? 8 : 0),
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: AppNetworkImage(p.image, fit: BoxFit.contain),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ─── Brand Screen (All Brands) ────────────────────────────────────
class BrandScreen extends StatelessWidget {
  const BrandScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final brands = context.read<StoreViewModel>().brands;
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => context.pop()),
        title: Text('Brand', style: AppTextStyles.heading3),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.2,
        ),
        itemCount: brands.length * 4,
        itemBuilder: (_, i) {
          final brand = brands[i % brands.length];
          return GestureDetector(
            onTap: () =>
                context.push(AppRoutes.brandProducts, extra: brand.name),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.divider),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                Text(brand.name.substring(0, 1),
                    style: AppTextStyles.heading4
                        .copyWith(fontStyle: FontStyle.italic)),
                const SizedBox(width: 8),
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(children: [
                      Flexible(
                          child: Text(brand.name,
                              style: AppTextStyles.body
                                  .copyWith(fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 4),
                      const Icon(Icons.verified,
                          color: AppColors.primary, size: 14),
                    ]),
                    Text('${brand.productCount} products',
                        style: AppTextStyles.small),
                  ],
                )),
              ]),
            ),
          );
        },
      ),
    );
  }
}

// ─── Brand Products Screen ────────────────────────────────────────
class BrandProductsScreen extends StatefulWidget {
  final String brandName;
  const BrandProductsScreen({super.key, required this.brandName});

  @override
  State<BrandProductsScreen> createState() => _BrandProductsScreenState();
}

class _BrandProductsScreenState extends State<BrandProductsScreen> {
  String _selectedFilter = 'Default';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final products = context
        .read<StoreViewModel>()
        .allProducts
        .where((p) => p.brand == widget.brandName)
        .toList();
    List<ProductModel> allProducts = products.isEmpty
        ? List.from(context.read<StoreViewModel>().allProducts)
        : List.from(products);

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.trim().toLowerCase();
      allProducts = allProducts
          .where((p) =>
              p.name.toLowerCase().contains(query) ||
              p.brand.toLowerCase().contains(query))
          .toList();
    }

    if (_selectedFilter == 'Price: Low to High') {
      allProducts.sort((a, b) => a.price.compareTo(b.price));
    } else if (_selectedFilter == 'Price: High to Low') {
      allProducts.sort((a, b) => b.price.compareTo(a.price));
    } else if (_selectedFilter == 'Newest') {
      allProducts.sort((a, b) =>
          (int.tryParse(b.id) ?? 0).compareTo(int.tryParse(a.id) ?? 0));
    }

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => context.pop()),
        title: Text('Brand', style: AppTextStyles.heading3),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: AppSearchBar(
              hint: 'Search products...',
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  border: Border.all(color: AppColors.divider),
                  borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Text(widget.brandName.substring(0, 1),
                    style: AppTextStyles.heading4
                        .copyWith(fontStyle: FontStyle.italic)),
                const SizedBox(width: 8),
                Text(widget.brandName,
                    style: AppTextStyles.body
                        .copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(width: 4),
                const Icon(Icons.verified, color: AppColors.primary, size: 14),
                const SizedBox(width: 4),
                Text('172 products', style: AppTextStyles.small),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                  border: Border.all(color: AppColors.divider),
                  borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    const Icon(Icons.tune, color: AppColors.grey, size: 18),
                    const SizedBox(width: 8),
                    Text('Filter', style: AppTextStyles.body),
                  ]),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      icon: const Icon(Icons.arrow_drop_down,
                          color: AppColors.textDark),
                      value: _selectedFilter,
                      style: AppTextStyles.body
                          .copyWith(color: AppColors.textDark),
                      items: [
                        'Default',
                        'Price: Low to High',
                        'Price: High to Low',
                        'Newest'
                      ].map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          setState(() {
                            _selectedFilter = newValue;
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemCount: allProducts.length,
              itemBuilder: (_, i) {
                final p = allProducts[i];
                return ProductCard(
                  product: p,
                  onTap: () => context.push(AppRoutes.productDetail, extra: p),
                  onWishlistTap: () =>
                      context.read<WishlistViewModel>().toggleWishlist(p),
                  onAddTap: () => context.read<CartViewModel>().addToCart(p),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Sub Categories Screen ────────────────────────────────────────
class SubCategoriesScreen extends StatelessWidget {
  final String category;
  const SubCategoriesScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final subCategories = [
      'Top $category',
      'Trending',
      'New Arrivals',
      'Featured'
    ];

    final storeVm = context.read<StoreViewModel>();
    final filteredProducts =
        storeVm.allProducts.where((p) => p.category == category).toList();

    final displayList = filteredProducts.isEmpty
        ? List<ProductModel>.from(storeVm.allProducts)
        : filteredProducts;

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => context.pop()),
        title: Text(category, style: AppTextStyles.heading3),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: subCategories.length,
        itemBuilder: (_, i) {
          List<ProductModel> products = [];
          if (i == 0) {
            products = List.from(displayList)
              ..sort((a, b) => b.price.compareTo(a.price));
          } else if (i == 1) {
            products = List.from(displayList)
              ..sort((a, b) => a.price.compareTo(b.price));
          } else if (i == 2) {
            products = List.from(displayList)
              ..sort((a, b) =>
                  (int.tryParse(b.id) ?? 0).compareTo(int.tryParse(a.id) ?? 0));
          } else {
            products = List.from(displayList.reversed);
          }
          final rowProducts = products.take(4).toList();

          if (rowProducts.isEmpty) return const SizedBox();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: subCategories[i],
                actionText: 'View all',
                onAction: () =>
                    context.push(AppRoutes.viewAllProducts, extra: category),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 160,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: rowProducts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, j) {
                    final p = rowProducts[j];
                    return GestureDetector(
                      onTap: () =>
                          context.push(AppRoutes.productDetail, extra: p),
                      child: Container(
                        width: 280,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.lightGrey,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Stack(
                              children: [
                                SizedBox(
                                  width: 80,
                                  height: 80,
                                  child: AppNetworkImage(p.image,
                                      fit: BoxFit.contain),
                                ),
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  child: Consumer<WishlistViewModel>(
                                    builder: (_, wishlistVm, __) {
                                      final isWishlisted =
                                          wishlistVm.isWishlisted(p.id);
                                      return GestureDetector(
                                        onTap: () {
                                          wishlistVm.toggleWishlist(p);
                                          showModernSnackBar(
                                            context,
                                            isWishlisted
                                                ? 'Saved to your Wishlist'
                                                : 'Removed from your Wishlist',
                                            icon: isWishlisted
                                                ? Icons.favorite
                                                : Icons.favorite_border,
                                            color: isWishlisted
                                                ? Colors.redAccent
                                                : const Color(0xFF555555),
                                          );
                                        },
                                        child: Icon(
                                          isWishlisted
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          size: 18,
                                          color: isWishlisted
                                              ? Colors.red
                                              : AppColors.grey,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(p.name,
                                    style: AppTextStyles.body
                                        .copyWith(fontWeight: FontWeight.w600),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                                Row(children: [
                                  Text(p.brand, style: AppTextStyles.small),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.verified,
                                      color: AppColors.primary, size: 12),
                                ]),
                                const SizedBox(height: 4),
                                if (p.originalPrice != null)
                                  Text(
                                      '\$${p.originalPrice!.toStringAsFixed(0)} - \$${p.price.toStringAsFixed(0)}',
                                      style: AppTextStyles.price
                                          .copyWith(fontSize: 14)),
                                GestureDetector(
                                  onTap: () {
                                    context.read<CartViewModel>().addToCart(p);
                                    showModernSnackBar(
                                      context,
                                      'Added to Cart Successfully',
                                      icon: Icons.check_circle_outline,
                                      color: const Color(0xFF4CAF50),
                                    );
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(top: 4),
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                        color: AppColors.primary,
                                        borderRadius: BorderRadius.circular(6)),
                                    child: const Icon(Icons.add,
                                        color: AppColors.white, size: 14),
                                  ),
                                ),
                              ],
                            )),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

// ─── View All Products Screen ─────────────────────────────────────
class ViewAllProductsScreen extends StatefulWidget {
  final String title;
  const ViewAllProductsScreen({super.key, required this.title});

  @override
  State<ViewAllProductsScreen> createState() => _ViewAllProductsScreenState();
}

class _ViewAllProductsScreenState extends State<ViewAllProductsScreen> {
  String _selectedFilter = 'Default';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Consumer<StoreViewModel>(
      builder: (_, storeVm, __) {
        if (storeVm.isLoading) {
          return Scaffold(
            backgroundColor: AppColors.white,
            appBar: AppBar(
              backgroundColor: AppColors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.black),
                onPressed: () => context.pop(),
              ),
              title: Text(widget.title, style: AppTextStyles.heading3),
            ),
            body: const ModernCenterLoader(),
          );
        }

        List<ProductModel> displayedProducts = [];
        if (widget.title == 'Popular Categories' ||
            widget.title == 'You might like' ||
            widget.title == 'View all') {
          displayedProducts = List.from(storeVm.allProducts);
        } else {
          displayedProducts = storeVm.allProducts
              .where((p) =>
                  p.category == widget.title ||
                  widget.title.contains(p.category))
              .toList();
          if (displayedProducts.isEmpty) {
            displayedProducts = List.from(storeVm.allProducts);
          }
        }

        if (_searchQuery.isNotEmpty) {
          final query = _searchQuery.trim().toLowerCase();
          displayedProducts = displayedProducts
              .where((p) =>
                  p.name.toLowerCase().contains(query) ||
                  p.brand.toLowerCase().contains(query))
              .toList();
        }

        if (_selectedFilter == 'Price: Low to High') {
          displayedProducts.sort((a, b) => a.price.compareTo(b.price));
        } else if (_selectedFilter == 'Price: High to Low') {
          displayedProducts.sort((a, b) => b.price.compareTo(a.price));
        } else if (_selectedFilter == 'Newest') {
          displayedProducts.sort((a, b) =>
              (int.tryParse(b.id) ?? 0).compareTo(int.tryParse(a.id) ?? 0));
        }

        return Scaffold(
          backgroundColor: AppColors.white,
          appBar: AppBar(
            backgroundColor: AppColors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.black),
              onPressed: () => context.pop(),
            ),
            title: Text(widget.title, style: AppTextStyles.heading3),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: AppSearchBar(
                  hint: 'Search products...',
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.divider),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        const Icon(Icons.tune, color: AppColors.grey, size: 18),
                        const SizedBox(width: 8),
                        Text('Filter', style: AppTextStyles.body),
                      ]),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          icon: const Icon(Icons.arrow_drop_down,
                              color: AppColors.textDark),
                          value: _selectedFilter,
                          style: AppTextStyles.body
                              .copyWith(color: AppColors.textDark),
                          items: [
                            'Default',
                            'Price: Low to High',
                            'Price: High to Low',
                            'Newest'
                          ]
                              .map((v) => DropdownMenuItem<String>(
                                  value: v, child: Text(v)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _selectedFilter = v);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: displayedProducts.isEmpty
                    ? Center(
                        child: Text('No products found',
                            style: AppTextStyles.body))
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                        itemCount: displayedProducts.length,
                        itemBuilder: (_, i) {
                          final p = displayedProducts[i];
                          return ProductCard(
                            product: p,
                            onTap: () =>
                                context.push(AppRoutes.productDetail, extra: p),
                            onWishlistTap: () => context
                                .read<WishlistViewModel>()
                                .toggleWishlist(p),
                            onAddTap: () =>
                                context.read<CartViewModel>().addToCart(p),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StoreHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double topPadding;

  _StoreHeaderDelegate({required this.child, required this.topPadding});

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -100,
          left: 0,
          right: 0,
          height: 200,
          child: Container(color: AppColors.primary),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: child,
        ),
      ],
    );
  }

  @override
  double get maxExtent => topPadding + 112;

  @override
  double get minExtent => topPadding + 112;

  @override
  bool shouldRebuild(covariant _StoreHeaderDelegate oldDelegate) {
    return oldDelegate.topPadding != topPadding || oldDelegate.child != child;
  }
}

class _StoreHeaderClipper extends CustomClipper<Path> {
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
