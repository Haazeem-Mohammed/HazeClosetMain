import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/widgets.dart';
import '../../core/router.dart';
import '../../core/services/share_service.dart';
import '../../viewmodels/viewmodels.dart';
import '../../viewmodels/currency_viewmodel.dart';
import '../../models/product_model.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductModel product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  bool _showMore = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductViewModel>().reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Consumer3<ProductViewModel, WishlistViewModel, CurrencyViewModel>(
      builder: (_, pVm, wVm, cVm, __) => Scaffold(
        backgroundColor: AppColors.white,
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildImageSection(p, wVm),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: p.originalPrice != null
                                    ? RichText(
                                        text: TextSpan(children: [
                                        TextSpan(
                                            text:
                                                '${cVm.formatPrice(p.originalPrice!)} - ',
                                            style: AppTextStyles.priceOld
                                                .copyWith(fontSize: 20)),
                                        TextSpan(
                                            text: cVm.formatPrice(p.price),
                                            style: AppTextStyles.price
                                                .copyWith(fontSize: 22)),
                                      ]))
                                    : RichText(
                                        text: TextSpan(children: [
                                        TextSpan(
                                            text: cVm.formatPrice(p.price),
                                            style: AppTextStyles.price
                                                .copyWith(fontSize: 22)),
                                      ])),
                              ),
                              IconButton(
                                  icon: const Icon(Icons.share_outlined),
                                  onPressed: () => ShareService.shareProduct(
                                        context: context,
                                        product: p,
                                      )),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(p.name, style: AppTextStyles.heading3),
                          const SizedBox(height: 4),
                          Row(children: [
                            Text('Stock: ', style: AppTextStyles.bodyLight),
                            Text(p.inStock ? 'In Stock' : 'Out of Stock',
                                style: AppTextStyles.body
                                    .copyWith(fontWeight: FontWeight.bold)),
                          ]),
                          const SizedBox(height: 8),
                          Row(children: [
                            Text(p.brand,
                                style: AppTextStyles.body
                                    .copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(width: 4),
                            if (p.isVerified)
                              const Icon(Icons.verified,
                                  color: AppColors.primary, size: 18),
                          ]),
                          if (p.colors != null || p.sizes != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.lightGrey,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text('Variation',
                                          style: AppTextStyles.heading4),
                                      if (pVm.selectedSize != null) ...[
                                        Text('Price: ',
                                            style: AppTextStyles.bodyLight),
                                        Text(cVm.formatPrice(p.price),
                                            style: AppTextStyles.body.copyWith(
                                                fontWeight: FontWeight.bold)),
                                        Text('Stock:',
                                            style: AppTextStyles.bodyLight),
                                        Text('In Stock',
                                            style: AppTextStyles.body.copyWith(
                                                fontWeight: FontWeight.bold)),
                                      ],
                                    ],
                                  ),
                                  if (pVm.selectedSize != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                          'This is a product of ${p.name} with ${pVm.selectedSize}',
                                          style: AppTextStyles.bodyLight),
                                    ),
                                ],
                              ),
                            ),
                          ],
                          if (p.colors != null) ...[
                            const SizedBox(height: 16),
                            Text('Color', style: AppTextStyles.heading4),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: p.colors!.map((c) {
                                final isSelected = pVm.selectedColor == c;
                                final colorMap = {
                                  'White': Colors.white,
                                  'Black': Colors.black,
                                  'Blue': AppColors.primary,
                                  'Red': Colors.red,
                                  'Green': Colors.green
                                };
                                return GestureDetector(
                                  onTap: () => pVm.selectColor(c),
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: colorMap[c] ?? Colors.grey,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.divider,
                                        width: isSelected ? 2 : 1,
                                      ),
                                    ),
                                    child: isSelected
                                        ? const Icon(Icons.check,
                                            color: AppColors.white, size: 18)
                                        : null,
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                          if (p.sizes != null) ...[
                            const SizedBox(height: 16),
                            Text('Storage', style: AppTextStyles.heading4),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: p.sizes!.map((s) {
                                final isSelected = pVm.selectedSize == s;
                                return GestureDetector(
                                  onTap: () => pVm.selectSize(s),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                              ? AppColors.primary
                                              : AppColors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.divider),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (isSelected)
                                          const Icon(Icons.check,
                                              color: AppColors.white, size: 14),
                                        if (isSelected)
                                          const SizedBox(width: 4),
                                        Text(s,
                                            style: AppTextStyles.body.copyWith(
                                              color: isSelected
                                                      ? AppColors.white
                                                      : AppColors.textDark,
                                            )),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                          const SizedBox(height: 16),
                          AppButton(
                              text: 'Checkout',
                              onPressed: () {
                                final cartItem = CartItemModel(
                                  product: p,
                                  quantity: pVm.quantity,
                                  selectedColor: pVm.selectedColor,
                                  selectedSize: pVm.selectedSize,
                                );
                                context.push(
                                  AppRoutes.checkout,
                                  extra: <CartItemModel>[cartItem],
                                );
                              }),
                          const SizedBox(height: 16),
                          Text('Description', style: AppTextStyles.heading4),
                          const SizedBox(height: 8),
                          Text(
                            _showMore
                                ? (p.description ?? '')
                                : '${(p.description ?? '').substring(0, (p.description ?? '').length > 80 ? 80 : (p.description ?? '').length)}...',
                            style: AppTextStyles.bodyLight,
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _showMore = !_showMore),
                            child: Text(_showMore ? 'show less' : 'show more',
                                style: AppTextStyles.body
                                    .copyWith(fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildBottomBar(context, widget.product),
          ],
        ),
      ),
    );
  }

  Widget _buildImageSection(ProductModel p, WishlistViewModel wVm) {
    return Stack(
      children: [
        GestureDetector(
          onTap: () => context.push(AppRoutes.productView, extra: p.image),
          child: Container(
            height: 280,
            width: double.infinity,
            color: AppColors.white,
            child: AppNetworkImage(p.image, fit: BoxFit.contain),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back)),
                IconButton(
                  onPressed: () {
                    wVm.toggleWishlist(p);
                    final isWishlisted = wVm.isWishlisted(p.id);
                    showModernSnackBar(
                      context, 
                      isWishlisted ? 'Saved to your Wishlist' : 'Removed from your Wishlist',
                      icon: isWishlisted ? Icons.favorite : Icons.favorite_border,
                      color: isWishlisted ? Colors.redAccent : const Color(0xFF555555),
                    );
                  },
                  icon: Icon(
                      wVm.isWishlisted(p.id)
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: wVm.isWishlisted(p.id)
                          ? Colors.red
                          : AppColors.textDark),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, ProductModel p) {
    return Consumer2<ProductViewModel, CartViewModel>(
      builder: (_, pVm, cartVm, __) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        decoration: BoxDecoration(
          color: AppColors.lightGrey,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                  color: AppColors.grey.withValues(alpha: 0.3),
                  shape: BoxShape.circle),
              child: IconButton(
                  onPressed: pVm.decrement, icon: const Icon(Icons.remove)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('${pVm.quantity}', style: AppTextStyles.heading4),
            ),
            Container(
              decoration: const BoxDecoration(
                  color: AppColors.primary, shape: BoxShape.circle),
              child: IconButton(
                  onPressed: pVm.increment,
                  icon: const Icon(Icons.add, color: AppColors.white)),
            ),
            const Spacer(),
            SizedBox(
              width: 180,
              child: AppButton(
                text: 'Add To Cart',
                color: AppColors.textDark,
                onPressed: () {
                  final added = cartVm.addToCart(p,
                      color: pVm.selectedColor, size: pVm.selectedSize, quantity: pVm.quantity);
                  
                  if (added) {
                    showModernSnackBar(
                      context, 
                      'Added to Cart Successfully',
                      icon: Icons.check_circle_outline,
                      color: const Color(0xFF4CAF50),
                    );
                  } else {
                    showModernSnackBar(
                      context, 
                      'Product is already in your cart',
                      icon: Icons.info_outline,
                      color: Colors.orange,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Product View (Fullscreen Image) ─────────────────────────────
class ProductViewScreen extends StatelessWidget {
  final String imageUrl;
  const ProductViewScreen({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: AppNetworkImage(imageUrl, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.close, size: 28),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
