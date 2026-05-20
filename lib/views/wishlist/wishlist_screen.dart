import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/widgets.dart';
import '../../core/router.dart';
import '../../viewmodels/viewmodels.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<WishlistViewModel, CartViewModel>(
      builder: (_, wVm, cartVm, __) => Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Text('Wishlist', style: AppTextStyles.heading2),
          actions: [
            IconButton(
                icon: const Icon(Icons.add, color: AppColors.black),
                onPressed: () =>
                    context.read<NavigationViewModel>().setCurrentIndex(1)),
          ],
        ),
        body: wVm.isLoading 
            ? const ModernCenterLoader()
            : wVm.items.isEmpty
                ? Center(
                    child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.favorite_border,
                          size: 80, color: AppColors.grey),
                      const SizedBox(height: 16),
                      Text('Your wishlist is empty',
                          style: AppTextStyles.bodyLight),
                    ],
                  ))
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: wVm.items.length,
                    itemBuilder: (_, i) {
                      final p = wVm.items[i];
                      return ProductCard(
                        product: p,
                        onTap: () =>
                            context.push(AppRoutes.productDetail, extra: p),
                        onWishlistTap: () => wVm.toggleWishlist(p),
                        onAddTap: () => cartVm.addToCart(p),
                      );
                    },
                  ),
      ),
    );
  }
}
