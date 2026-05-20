import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../../models/product_model.dart';
import '../../viewmodels/viewmodels.dart';
import '../../viewmodels/currency_viewmodel.dart';
import 'package:cached_network_image/cached_network_image.dart';

// ─── App Network Image ───────────────────────────────────────────
class AppNetworkImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;

  const AppNetworkImage(
    this.imageUrl, {
    super.key,
    this.fit = BoxFit.contain,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return const Icon(Icons.image_not_supported,
          color: AppColors.grey, size: 60);
    }

    // Fallback if the image hasn't been migrated and is still a local asset
    if (!imageUrl.startsWith('http')) {
      return Image.asset(
        imageUrl,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported,
            color: AppColors.grey, size: 60),
      );
    }

    // CachedNetworkImage has strict XHR CORS limitations on Web.
    // Use Flutter's native Image.network on the web which renders an <img> tag
    // inside the HTML renderer and avoids XHR completely.
    if (kIsWeb) {
      return Image.network(
        imageUrl,
        fit: fit,
        width: width,
        height: height,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const ModernCenterLoader();
        },
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.broken_image, color: AppColors.grey, size: 60),
      );
    }

    // Standard CachedNetworkImage usage for Android/iOS
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      width: width,
      height: height,
      placeholder: (context, url) => const ModernCenterLoader(),
      errorWidget: (context, url, error) =>
          const Icon(Icons.broken_image, color: AppColors.grey, size: 60),
    );
  }
}

// ─── Modern Loader ───────────────────────────────────────────────
class ModernCenterLoader extends StatelessWidget {
  const ModernCenterLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SpinKitThreeBounce(
        color: AppColors.primary,
        size: 30.0,
      ),
    );
  }
}

// ─── Modern Pop-up Overlay ───────────────────────────────────────
void showModernSnackBar(BuildContext context, String message,
    {IconData? icon, Color? color}) {
  ScaffoldMessenger.of(context).clearSnackBars();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      elevation: 6,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: color ?? const Color(0xFF2E2E2E),
      duration: const Duration(milliseconds: 1500),
      content: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.white, size: 22),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

// ─── Custom Button ────────────────────────────────────────────────
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isOutlined;
  final bool isLoading;
  final Color? color;
  final double? width;

  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isOutlined = false,
    this.isLoading = false,
    this.color,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: 54,
      child: isOutlined
          ? OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.black, width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(text,
                  style: AppTextStyles.button.copyWith(color: AppColors.black)),
            )
          : ElevatedButton(
              onPressed: isLoading ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: color ?? AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: isLoading
                  ? const CircularProgressIndicator(color: AppColors.white)
                  : Text(text, style: AppTextStyles.button),
            ),
    );
  }
}

// ─── Custom TextField ─────────────────────────────────────────────
class AppTextField extends StatelessWidget {
  final String hint;
  final IconData? prefixIcon;
  final Widget? suffixWidget;
  final bool obscure;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const AppTextField({
    super.key,
    required this.hint,
    this.prefixIcon,
    this.suffixWidget,
    this.obscure = false,
    this.controller,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
      style: AppTextStyles.body,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTextStyles.bodyLight,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: AppColors.grey, size: 20)
            : null,
        suffixIcon: suffixWidget,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        filled: true,
        fillColor: AppColors.white,
      ),
    );
  }
}

// ─── Product Card ─────────────────────────────────────────────────
class ProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final VoidCallback? onWishlistTap;
  final bool Function()? onAddTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.onWishlistTap,
    this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(12)),
                    child: Container(
                      width: double.infinity,
                      color: AppColors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: _buildImage(product.image),
                      ),
                    ),
                  ),
                  if (product.discountPercent != null &&
                      product.discountPercent! > 0)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('${product.discountPercent}%',
                            style: AppTextStyles.small.copyWith(
                                color: AppColors.black,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Consumer<WishlistViewModel>(
                      builder: (_, wVm, __) {
                        final isWishlisted = wVm.isWishlisted(product.id);
                        return GestureDetector(
                          onTap: () {
                            onWishlistTap?.call();
                            showModernSnackBar(
                              context,
                              isWishlisted
                                  ? 'Removed from your Wishlist'
                                  : 'Saved to your Wishlist',
                              icon: isWishlisted
                                  ? Icons.favorite_border
                                  : Icons.favorite,
                              color: isWishlisted
                                  ? const Color(0xFF555555)
                                  : Colors.redAccent,
                            );
                          },
                          child: Icon(
                            isWishlisted
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: isWishlisted ? Colors.red : AppColors.grey,
                            size: 20,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      style: AppTextStyles.heading4,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  Row(
                    children: [
                      Text(product.brand, style: AppTextStyles.small),
                      const SizedBox(width: 4),
                      if (product.isVerified)
                        const Icon(Icons.verified,
                            color: AppColors.primary, size: 14),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Consumer<CurrencyViewModel>(
                        builder: (context, cVm, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (product.originalPrice != null)
                              Text(cVm.formatPrice(product.originalPrice!),
                                  style: AppTextStyles.priceOld),
                            Text(cVm.formatPrice(product.price),
                                style: AppTextStyles.price),
                          ],
                        ),
                      ),
                      if (onAddTap != null)
                        GestureDetector(
                          onTap: () {
                            final added = onAddTap?.call() ?? false;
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
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.textDark,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.add,
                                color: AppColors.white, size: 18),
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

  Widget _buildImage(String path) {
    return AppNetworkImage(path, fit: BoxFit.contain);
  }
}

// ─── Social Auth Button ───────────────────────────────────────────
class SocialButton extends StatelessWidget {
  final String iconPath;
  final VoidCallback onTap;

  const SocialButton({super.key, required this.iconPath, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.divider),
          color: AppColors.white,
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Image.asset(iconPath,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.public, color: AppColors.grey)),
        ),
      ),
    );
  }
}

// ─── Section Header ───────────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onAction;

  const SectionHeader(
      {super.key, required this.title, this.actionText, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: Text(title, style: AppTextStyles.heading3)),
        if (actionText != null)
          GestureDetector(
            onTap: onAction,
            child: Text(actionText!,
                style: AppTextStyles.link
                    .copyWith(decoration: TextDecoration.none)),
          ),
      ],
    );
  }
}

// ─── Bottom Nav Bar ───────────────────────────────────────────────
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const AppBottomNav(
      {super.key, required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: AppColors.black,
      unselectedItemColor: AppColors.black.withValues(alpha: 0.5),
      showUnselectedLabels: true,
      items: const [
        BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home'),
        BottomNavigationBarItem(
            icon: Icon(Icons.storefront_outlined),
            activeIcon: Icon(Icons.storefront),
            label: 'Store'),
        BottomNavigationBarItem(
            icon: Icon(Icons.favorite_border),
            activeIcon: Icon(Icons.favorite),
            label: 'Wishlist'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile'),
      ],
    );
  }
}

// ─── Search Bar Widget ────────────────────────────────────────────
class AppSearchBar extends StatelessWidget {
  final String hint;
  final Function(String)? onChanged;

  const AppSearchBar(
      {super.key, this.hint = 'Search in Store', this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          const BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.12), blurRadius: 14)
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: [
            const Icon(Icons.search, color: AppColors.grey, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: TextField(
                onChanged: onChanged,
                style: AppTextStyles.body,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: AppTextStyles.bodyLight,
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
