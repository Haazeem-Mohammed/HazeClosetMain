import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/widgets.dart';
import '../../core/router.dart';
import '../../viewmodels/viewmodels.dart';
import '../../viewmodels/currency_viewmodel.dart';
import '../../models/product_model.dart';

// ─── Cart Screen ──────────────────────────────────────────────────
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<CartViewModel, CurrencyViewModel>(
      builder: (_, vm, cVm, __) => Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.black),
              onPressed: () => context.pop()),
          title: Text('Cart', style: AppTextStyles.heading3),
        ),
        body: vm.items.isEmpty
            ? Center(
                child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shopping_cart_outlined,
                      size: 80, color: AppColors.grey),
                  const SizedBox(height: 16),
                  Text('Your cart is empty', style: AppTextStyles.bodyLight),
                ],
              ))
            : Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: vm.items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) =>
                          _CartItemTile(item: vm.items[i], vm: vm, cVm: cVm),
                    ),
                  ),
                  _buildCheckoutBar(context, vm, cVm),
                ],
              ),
      ),
    );
  }

  Widget _buildCheckoutBar(
      BuildContext context, CartViewModel vm, CurrencyViewModel cVm) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: AppButton(
        text: 'Checkout ${cVm.formatPrice(vm.total)}',
        onPressed: () => context.push(AppRoutes.checkout),
      ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  final CartItemModel item;
  final CartViewModel vm;
  final CurrencyViewModel cVm;
  const _CartItemTile(
      {required this.item, required this.vm, required this.cVm});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.productDetail, extra: item.product),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
                color: AppColors.lightGrey,
                borderRadius: BorderRadius.circular(10)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AppNetworkImage(
                item.product.image.isNotEmpty
                    ? item.product.image
                    : 'https://via.placeholder.com/150',
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(item.product.brand, style: AppTextStyles.small),
                  const SizedBox(width: 4),
                  if (item.product.isVerified)
                    const Icon(Icons.verified,
                        color: AppColors.primary, size: 12),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _showEditSheet(context),
                    child: const Icon(Icons.edit_outlined,
                        size: 18, color: AppColors.grey),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => vm.removeFromCart(item),
                    child: const Icon(Icons.delete_outline,
                        size: 18, color: Colors.red),
                  ),
                ]),
                Text(item.product.name,
                    style: AppTextStyles.body
                        .copyWith(fontWeight: FontWeight.w600)),
                if (item.selectedColor != null || item.selectedSize != null)
                  Text(
                      'Color ${item.selectedColor ?? 'N/A'} - Size ${item.selectedSize ?? 'N/A'}',
                      style: AppTextStyles.small),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _QtyBtn(
                        icon: Icons.remove,
                        onTap: () => vm.decrementQuantity(item)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child:
                          Text('${item.quantity}', style: AppTextStyles.body),
                    ),
                    _QtyBtn(
                        icon: Icons.add,
                        onTap: () => vm.incrementQuantity(item),
                        filled: true),
                    const Spacer(),
                    Text(cVm.formatPrice(item.totalPrice),
                        style: AppTextStyles.price),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showEditSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _EditCartItemSheet(item: item, vm: vm),
    );
  }
}

class _EditCartItemSheet extends StatefulWidget {
  final CartItemModel item;
  final CartViewModel vm;
  const _EditCartItemSheet({required this.item, required this.vm});

  @override
  State<_EditCartItemSheet> createState() => _EditCartItemSheetState();
}

class _EditCartItemSheetState extends State<_EditCartItemSheet> {
  String? _color;
  String? _size;

  @override
  void initState() {
    super.initState();
    _color = widget.item.selectedColor;
    _size = widget.item.selectedSize;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.item.product;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
              child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Text('Edit Item Details', style: AppTextStyles.heading3),
          const SizedBox(height: 16),
          if (p.colors != null) ...[
            Text('Color', style: AppTextStyles.heading4),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: p.colors!.map((c) {
                final isSelected = _color == c;
                return GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.white,
                      border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.divider),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(c,
                        style: AppTextStyles.body.copyWith(
                          color:
                              isSelected ? AppColors.white : AppColors.textDark,
                        )),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
          if (p.sizes != null) ...[
            Text('Size', style: AppTextStyles.heading4),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: p.sizes!.map((s) {
                final isSelected = _size == s;
                return GestureDetector(
                  onTap: () => setState(() => _size = s),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.white,
                      border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.divider),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(s,
                        style: AppTextStyles.body.copyWith(
                          color:
                              isSelected ? AppColors.white : AppColors.textDark,
                        )),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
          AppButton(
            text: 'Save Changes',
            onPressed: () {
              widget.vm.updateCartItem(widget.item, color: _color, size: _size);
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;
  const _QtyBtn({required this.icon, required this.onTap, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.lightGrey,
          shape: BoxShape.circle,
        ),
        child: Icon(icon,
            size: 16, color: filled ? AppColors.white : AppColors.textDark),
      ),
    );
  }
}

// ─── Order Review Screen ──────────────────────────────────────────
class OrderReviewScreen extends StatelessWidget {
  const OrderReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer3<CartViewModel, ProfileViewModel, CurrencyViewModel>(
      builder: (_, cartVm, profileVm, cVm, __) => Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.black),
              onPressed: () => context.pop()),
          title: Text('Order Review', style: AppTextStyles.heading3),
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...cartVm.items.map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child:
                              _CartItemTile(item: item, vm: cartVm, cVm: cVm),
                        )),
                    const SizedBox(height: 8),
                    _PromoField(),
                    const SizedBox(height: 16),
                    _PriceSummary(vm: cartVm, cVm: cVm),
                    const SizedBox(height: 16),
                    _SectionCard(
                      title: 'Payment Method',
                      onChange: () => _showPaymentSheet(context, cartVm),
                      child: Row(children: [
                        Image.asset(cartVm.selectedPaymentMethod['image']!,
                            width: 44,
                            height: 44,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.payment)),
                        const SizedBox(width: 12),
                        Text(cartVm.selectedPaymentMethod['name']!,
                            style: AppTextStyles.body
                                .copyWith(fontWeight: FontWeight.bold)),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: 'Shipping Address',
                      onChange: () => _showAddressSheet(context, profileVm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: profileVm.selectedAddress != null
                            ? [
                                Text(profileVm.selectedAddress!.name,
                                    style: AppTextStyles.body
                                        .copyWith(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Row(children: [
                                  const Icon(Icons.phone_outlined,
                                      size: 16, color: AppColors.grey),
                                  const SizedBox(width: 6),
                                  Text(profileVm.selectedAddress!.phone,
                                      style: AppTextStyles.small),
                                ]),
                                const SizedBox(height: 4),
                                Row(children: [
                                  const Icon(Icons.person_outline,
                                      size: 16, color: AppColors.grey),
                                  const SizedBox(width: 6),
                                  Text(profileVm.selectedAddress!.fullAddress,
                                      style: AppTextStyles.small),
                                ]),
                              ]
                            : [
                                Text('No Address Added',
                                    style: AppTextStyles.body.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red)),
                                const SizedBox(height: 4),
                                Text(
                                    'Please tap "Change" to add a new shipping address.',
                                    style: AppTextStyles.small),
                              ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: AppButton(
                text: 'Place Order ${cVm.formatPrice(cartVm.total)}',
                onPressed: () async {
                  if (profileVm.selectedAddress == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Please add a shipping address before checkout!',
                            style: TextStyle(color: Colors.white)),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }
                  // Snapshot the address for Firestore storage
                  final addr = profileVm.selectedAddress!;
                  final shippingSnapshot = {
                    'name': addr.name,
                    'phone': addr.phone,
                    'street': addr.street,
                    'city': addr.city,
                    'state': addr.state,
                    'postalCode': addr.postalCode,
                    'country': addr.country,
                  };
                  try {
                    await profileVm.placeOrder(
                      cartVm.total,
                      cartVm.items,
                      paymentMethod: cartVm.selectedPaymentMethod['name'] ?? '',
                      shippingAddress: shippingSnapshot,
                    );
                    cartVm.clearCart();
                    if (context.mounted) context.go(AppRoutes.paymentSuccess);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Order failed: $e',
                            style: const TextStyle(color: Colors.white)),
                        backgroundColor: Colors.red,
                      ));
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddressSheet(BuildContext context, ProfileViewModel profileVm) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => ChangeNotifierProvider.value(
        value: profileVm,
        child: Consumer<ProfileViewModel>(
          builder: (_, vm, __) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: AppColors.divider,
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 16),
                Text('Select Address', style: AppTextStyles.heading3),
                const SizedBox(height: 16),
                ...vm.addresses.asMap().entries.map((e) => GestureDetector(
                      onTap: () {
                        vm.selectAddress(e.key);
                        Navigator.pop(context);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: e.value.isSelected
                              ? AppColors.selectedAddress
                              : AppColors.white,
                          border: Border.all(
                              color: e.value.isSelected
                                  ? AppColors.primary
                                  : AppColors.divider),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                                child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.value.name,
                                    style: AppTextStyles.body.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: e.value.isSelected
                                            ? AppColors.white
                                            : AppColors.textDark)),
                                Text(e.value.phone,
                                    style: AppTextStyles.small.copyWith(
                                        color: e.value.isSelected
                                            ? AppColors.white
                                            : AppColors.textLight)),
                                Text(e.value.fullAddress,
                                    style: AppTextStyles.small.copyWith(
                                        color: e.value.isSelected
                                            ? AppColors.white
                                            : AppColors.textLight)),
                              ],
                            )),
                            if (e.value.isSelected)
                              Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.check,
                                    color: AppColors.white, size: 16),
                              ),
                          ],
                        ),
                      ),
                    )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPaymentSheet(BuildContext context, CartViewModel vm) {
    final methods = [
      {
        'image': 'assets/icons/payment_methods/cod.png',
        'name': 'Cash on delivery'
      },
      {'image': 'assets/icons/payment_methods/visa.png', 'name': 'VISA'},
      {
        'image': 'assets/icons/payment_methods/master-card.png',
        'name': 'Master Card'
      },
      {'image': 'assets/icons/payment_methods/paypal.png', 'name': 'Paypal'},
      {
        'image': 'assets/icons/payment_methods/paystack.png',
        'name': 'Easypaisa'
      },
      {
        'image': 'assets/icons/payment_methods/apple-pay.png',
        'name': 'Apple Pay'
      },
      {
        'image': 'assets/icons/payment_methods/google-pay.png',
        'name': 'Google Pay'
      },
      {'image': 'assets/icons/payment_methods/paytm.png', 'name': 'Paytm'},
      {
        'image': 'assets/icons/payment_methods/credit-card.png',
        'name': 'Credit Card'
      },
    ];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
                child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Text('Payment Method', style: AppTextStyles.heading3),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: methods
                      .map((m) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 44,
                              height: 44,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                  color: AppColors.lightGrey,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Image.asset(m['image']!,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                      Icons.payment,
                                      color: AppColors.primary)),
                            ),
                            title: Text(m['name']!,
                                style: AppTextStyles.body
                                    .copyWith(fontWeight: FontWeight.bold)),
                            onTap: () {
                              vm.selectPaymentMethod(m);
                              Navigator.pop(context);
                            },
                          ))
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromoField extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Promo code',
                hintStyle: AppTextStyles.bodyLight,
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
                color: AppColors.grey.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8)),
            child: Text('Apply',
                style: AppTextStyles.body.copyWith(color: AppColors.grey)),
          ),
        ],
      ),
    );
  }
}

class _PriceSummary extends StatelessWidget {
  final CartViewModel vm;
  final CurrencyViewModel cVm;
  const _PriceSummary({required this.vm, required this.cVm});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          _PriceRow(label: 'Subtotal', value: cVm.formatPrice(vm.subtotal)),
          const SizedBox(height: 8),
          _PriceRow(
              label: 'Shipping Fee', value: cVm.formatPrice(vm.shippingFee)),
          const SizedBox(height: 8),
          _PriceRow(label: 'Tax Fee', value: cVm.formatPrice(vm.taxFee)),
          const Divider(height: 20),
          _PriceRow(
              label: 'Order Total',
              value: cVm.formatPrice(vm.total),
              bold: true),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label, value;
  final bool bold;
  const _PriceRow(
      {required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: bold ? AppTextStyles.heading4 : AppTextStyles.bodyLight),
        Text(value, style: bold ? AppTextStyles.heading4 : AppTextStyles.body),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final VoidCallback onChange;
  final Widget child;
  const _SectionCard(
      {required this.title, required this.onChange, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: AppTextStyles.heading4),
              GestureDetector(
                  onTap: onChange,
                  child: Text('Change',
                      style: AppTextStyles.body
                          .copyWith(color: AppColors.primary))),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

// ─── Payment Success ──────────────────────────────────────────────
class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Image.asset(
                  'assets/icons/payment_methods/successful_payment_icon.png',
                  height: 200,
                  errorBuilder: (_, __, ___) => const Icon(Icons.check_circle,
                      size: 120, color: AppColors.success)),
              const SizedBox(height: 32),
              Text('Payment Success!',
                  style: AppTextStyles.heading1, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('Your item will be shipped soon!',
                  style: AppTextStyles.bodyLight, textAlign: TextAlign.center),
              const Spacer(),
              AppButton(
                  text: 'Continue Shopping',
                  onPressed: () => context.go(AppRoutes.main)),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
