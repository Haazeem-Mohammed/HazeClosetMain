import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/router.dart';
import '../../core/widgets/widgets.dart';
import '../../models/product_model.dart';
import '../../viewmodels/viewmodels.dart';
import '../../viewmodels/currency_viewmodel.dart';

/// Immutable value object that holds computed price data for the checkout UI.
/// Created once from the resolved item list; never reads from CartViewModel
/// directly so it works identically for both the cart-flow and Buy-Now flow.
class _CheckoutData {
  final List<CartItemModel> items;
  final double subtotal;
  final double shippingFee;
  final double taxFee;
  final double total;

  static const double _kShipping = 32.0;
  static const double _kTaxRate  = 0.029;

  _CheckoutData(this.items)
      : subtotal    = items.fold(0.0, (s, i) => s + i.totalPrice),
        shippingFee = items.isEmpty ? 0.0 : _kShipping,
        taxFee      = items.isEmpty ? 0.0 : items.fold(0.0, (s, i) => s + i.totalPrice) * _kTaxRate,
        total       = items.fold(0.0, (s, i) => s + i.totalPrice) +
                      (items.isEmpty ? 0.0 : _kShipping) +
                      (items.isEmpty ? 0.0 : items.fold(0.0, (s, i) => s + i.totalPrice) * _kTaxRate);
}

/// CheckoutScreen
/// ─────────────────────────────────────────────────────────────────────────
/// Supports two entry points:
///  • Cart flow   — [buyNowItems] is null → items come from CartViewModel.
///  • Buy-Now flow — [buyNowItems] is a pre-built list (e.g. single product
///    from ProductDetailScreen). Cart is NOT modified or cleared.
///
/// In both cases, price calculations (subtotal / shipping / tax / total) are
/// computed by [_CheckoutData] from the resolved item list, so the numbers
/// are always correct regardless of entry point.
class CheckoutScreen extends StatelessWidget {
  /// When non-null, the screen operates in "Buy Now" mode and uses these
  /// items instead of whatever is in the CartViewModel.
  final List<CartItemModel>? buyNowItems;

  const CheckoutScreen({super.key, this.buyNowItems});

  // ── Payment methods available ────────────────────────────────────────────
  static const List<Map<String, String>> _paymentMethods = [
    {'image': 'assets/icons/payment_methods/cod.png', 'name': 'Cash on Delivery'},
    {'image': 'assets/icons/payment_methods/visa.png', 'name': 'VISA'},
    {'image': 'assets/icons/payment_methods/master-card.png', 'name': 'Master Card'},
    {'image': 'assets/icons/payment_methods/paypal.png', 'name': 'Paypal'},
    {'image': 'assets/icons/payment_methods/paystack.png', 'name': 'Easypaisa'},
    {'image': 'assets/icons/payment_methods/apple-pay.png', 'name': 'Apple Pay'},
    {'image': 'assets/icons/payment_methods/google-pay.png', 'name': 'Google Pay'},
    {'image': 'assets/icons/payment_methods/paytm.png', 'name': 'Paytm'},
    {'image': 'assets/icons/payment_methods/credit-card.png', 'name': 'Credit Card'},
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer3<CartViewModel, ProfileViewModel, CurrencyViewModel>(
      builder: (_, cartVm, profileVm, cVm, __) {
        // ── Determine which item list to use ─────────────────────────────
        // buyNowItems != null  →  Buy-Now flow (single product, skip cart)
        // buyNowItems == null  →  Cart flow    (read from CartViewModel)
        final isBuyNow = buyNowItems != null;

        // In Cart-flow only: wait for Firestore to finish loading
        if (!isBuyNow && cartVm.isCartLoading) {
          return Scaffold(
            backgroundColor: AppColors.white,
            appBar: _buildAppBar(context),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        // Resolve the active items list
        final resolvedItems = isBuyNow ? buyNowItems! : cartVm.items;

        // Compute prices from the resolved list — always correct regardless
        // of which flow triggered the screen.
        final data = _CheckoutData(resolvedItems);

        // ── Empty state (Cart-flow only — Buy-Now always has 1 item) ────
        if (!isBuyNow && resolvedItems.isEmpty) {
          return Scaffold(
            backgroundColor: AppColors.white,
            appBar: _buildAppBar(context),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shopping_cart_outlined,
                        size: 72, color: AppColors.grey),
                    const SizedBox(height: 16),
                    Text('Your cart is empty',
                        style: AppTextStyles.heading3
                            .copyWith(color: AppColors.textLight)),
                    const SizedBox(height: 8),
                    Text(
                      'Add items to your cart before checking out.',
                      style: AppTextStyles.bodyLight,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Go Shopping'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // ── Full checkout UI ─────────────────────────────────────────────
        return Scaffold(
          backgroundColor: AppColors.white,
          appBar: _buildAppBar(context),
          body: Column(
            children: [
              // ── Scrollable content ─────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Section: Order Items
                      _SectionHeader(
                          title: 'Order Items (${data.items.fold(0, (acc, i) => acc + i.quantity)})'),
                      const SizedBox(height: 8),
                      _OrderItemsList(items: resolvedItems, cVm: cVm),

                      const SizedBox(height: 16),
                      const Divider(color: AppColors.divider),
                      const SizedBox(height: 8),

                      // Section: Price Summary
                      _SectionHeader(title: 'Price Breakdown'),
                      const SizedBox(height: 8),
                      _PriceSummaryCard(data: data, cVm: cVm),

                      const SizedBox(height: 16),

                      // Section: Payment Method
                      _SectionCard(
                        title: 'Payment Method',
                        actionLabel: 'Change',
                        onTap: () => _showPaymentSheet(context, cartVm),
                        child: _PaymentMethodTile(
                            method: cartVm.selectedPaymentMethod),
                      ),

                      const SizedBox(height: 12),

                      // Section: Shipping Address
                      _SectionCard(
                        title: 'Shipping Address',
                        actionLabel:
                            profileVm.addresses.isEmpty ? 'Add' : 'Change',
                        onTap: () => _showAddressSheet(context, profileVm),
                        child: profileVm.selectedAddress != null
                            ? _AddressTile(address: profileVm.selectedAddress!)
                            : _NoAddressPrompt(),
                      ),

                      const SizedBox(height: 16),

                      // Firestore note
                      _FirestoreInfoBanner(),

                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),

              // ── Sticky Place Order button ──────────────────────────────
              _PlaceOrderBar(
                data: data,
                cartVm: cartVm,
                profileVm: profileVm,
                cVm: cVm,
                // Cart is only cleared when operating in cart-flow
                clearCartOnSuccess: !isBuyNow,
              ),
            ],
          ),
        );
      },
    );
  }

  // ── AppBar ─────────────────────────────────────────────────────────────
  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.black),
        onPressed: () => context.pop(),
      ),
      title: Text('Checkout', style: AppTextStyles.heading3),
    );
  }

  // ── Bottom Sheets ──────────────────────────────────────────────────────
  void _showPaymentSheet(BuildContext context, CartViewModel vm) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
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
            Text('Select Payment Method', style: AppTextStyles.heading3),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: _paymentMethods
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
                            trailing:
                                vm.selectedPaymentMethod['name'] == m['name']
                                    ? const Icon(Icons.check_circle,
                                        color: AppColors.primary)
                                    : null,
                            onTap: () {
                              vm.selectPaymentMethod(m);
                              Navigator.pop(context);
                            },
                          ))
                      .toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showAddressSheet(BuildContext context, ProfileViewModel profileVm) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      isScrollControlled: true,
      builder: (_) => ChangeNotifierProvider.value(
        value: profileVm,
        child: Consumer<ProfileViewModel>(
          builder: (_, vm, __) => Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            ),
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
                Text('Select Delivery Address', style: AppTextStyles.heading3),
                const SizedBox(height: 12),
                if (vm.addresses.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(Icons.location_off_outlined,
                              size: 48, color: AppColors.grey),
                          const SizedBox(height: 8),
                          Text('No saved address',
                              style: AppTextStyles.bodyLight),
                          const SizedBox(height: 12),
                          AppButton(
                            text: 'Add Address',
                            onPressed: () {
                              Navigator.pop(context);
                              context.push(AppRoutes.addAddress);
                            },
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  ...vm.addresses.asMap().entries.map((e) => GestureDetector(
                        onTap: () {
                          vm.selectAddress(e.key);
                          Navigator.pop(context);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: e.value.isSelected
                                ? AppColors.cardBg
                                : AppColors.white,
                            border: Border.all(
                                color: e.value.isSelected
                                    ? AppColors.primary
                                    : AppColors.divider),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                e.value.isSelected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: e.value.isSelected
                                    ? AppColors.primary
                                    : AppColors.grey,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(e.value.name,
                                        style: AppTextStyles.body.copyWith(
                                            fontWeight: FontWeight.bold)),
                                    Text(e.value.phone,
                                        style: AppTextStyles.small.copyWith(
                                            color: AppColors.textLight)),
                                    Text(e.value.fullAddress,
                                        style: AppTextStyles.small.copyWith(
                                            color: AppColors.textLight)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      context.push(AppRoutes.addAddress);
                    },
                    icon: const Icon(Icons.add_location_alt_outlined,
                        color: AppColors.primary),
                    label: Text('Add New Address',
                        style: AppTextStyles.body
                            .copyWith(color: AppColors.primary)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Order Items List ──────────────────────────────────────────────────────
class _OrderItemsList extends StatelessWidget {
  final List<CartItemModel> items;
  final CurrencyViewModel cVm;
  const _OrderItemsList({required this.items, required this.cVm});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _OrderItemRow(item: items[i], cVm: cVm),
    );
  }
}

class _OrderItemRow extends StatelessWidget {
  final CartItemModel item;
  final CurrencyViewModel cVm;
  const _OrderItemRow({required this.item, required this.cVm});

  @override
  Widget build(BuildContext context) {
    final p = item.product;
    return Row(
      children: [
        // ── Product image (Firebase Storage HTTPS URL) ─────────────────
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 64,
            height: 64,
            child: CachedNetworkImage(
              imageUrl: p.image.isNotEmpty ? p.image : 'https://via.placeholder.com/150',
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: AppColors.lightGrey),
              errorWidget: (_, __, ___) => Container(color: AppColors.lightGrey, child: const Icon(Icons.image, color: AppColors.grey)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // ── Name & variants ───────────────────────────────────────────
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name,
                  style:
                      AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              if (item.selectedColor != null || item.selectedSize != null)
                Text(
                  [
                    if (item.selectedColor != null)
                      'Color: ${item.selectedColor}',
                    if (item.selectedSize != null)
                      'Size: ${item.selectedSize}',
                  ].join('  ·  '),
                  style: AppTextStyles.small
                      .copyWith(color: AppColors.textLight),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // ── Quantity × price ──────────────────────────────────────────
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('×${item.quantity}',
                style:
                    AppTextStyles.small.copyWith(color: AppColors.textLight)),
            Text(cVm.formatPrice(item.totalPrice),
                style:
                    AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }
}

// ─── Price Summary Card ────────────────────────────────────────────────────
// Receives the pre-computed [_CheckoutData] so prices are identical whether
// the user came from the Cart or tapped "Buy Now" on a product page.
class _PriceSummaryCard extends StatelessWidget {
  final _CheckoutData data;
  final CurrencyViewModel cVm;
  const _PriceSummaryCard({required this.data, required this.cVm});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.lightGrey,
          borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          _PriceRow('Subtotal', cVm.formatPrice(data.subtotal)),
          const SizedBox(height: 8),
          _PriceRow('Shipping Fee', cVm.formatPrice(data.shippingFee)),
          const SizedBox(height: 8),
          _PriceRow('Tax', cVm.formatPrice(data.taxFee)),
          const Divider(height: 18, color: AppColors.divider),
          _PriceRow('Total', cVm.formatPrice(data.total), bold: true),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _PriceRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: bold ? AppTextStyles.heading4 : AppTextStyles.bodyLight),
          Text(value,
              style: bold
                  ? AppTextStyles.heading4.copyWith(color: AppColors.primary)
                  : AppTextStyles.body),
        ],
      );
}

// ─── Section Card ──────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onTap;
  final Widget child;
  const _SectionCard({
    required this.title,
    required this.actionLabel,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: AppTextStyles.heading4),
              GestureDetector(
                onTap: onTap,
                child: Text(actionLabel,
                    style: AppTextStyles.body
                        .copyWith(color: AppColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) => Text(title,
      style: AppTextStyles.heading4.copyWith(fontWeight: FontWeight.w700));
}

// ─── Payment Method Tile ───────────────────────────────────────────────────
class _PaymentMethodTile extends StatelessWidget {
  final Map<String, String> method;
  const _PaymentMethodTile({required this.method});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: AppColors.lightGrey,
              borderRadius: BorderRadius.circular(8)),
          child: Image.asset(
            method['image'] ?? '',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.payment, color: AppColors.primary),
          ),
        ),
        const SizedBox(width: 12),
        Text(method['name'] ?? '',
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
      ],
    );
  }
}

// ─── Address Tile ──────────────────────────────────────────────────────────
class _AddressTile extends StatelessWidget {
  final AddressModel address;
  const _AddressTile({required this.address});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Icon(Icons.person_outline,
              size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(address.name,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          const Icon(Icons.phone_outlined, size: 16, color: AppColors.grey),
          const SizedBox(width: 6),
          Text(address.phone, style: AppTextStyles.small),
        ]),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.location_on_outlined,
                size: 16, color: AppColors.grey),
            const SizedBox(width: 6),
            Expanded(
                child: Text(address.fullAddress,
                    style: AppTextStyles.small
                        .copyWith(color: AppColors.textLight))),
          ],
        ),
      ],
    );
  }
}

class _NoAddressPrompt extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.warning_amber_outlined,
            color: Colors.orange, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text('No address selected. Tap "Add" to add one.',
              style: AppTextStyles.small.copyWith(color: Colors.orange)),
        ),
      ],
    );
  }
}

// ─── Firestore Info Banner ─────────────────────────────────────────────────
class _FirestoreInfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Placing the order creates a document in the Firestore "orders" '
              'collection with: orderId, userId, items, totalAmount, orderDate '
              'and status: "pending".',
              style: AppTextStyles.small
                  .copyWith(color: AppColors.primary, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Sticky Place Order Bar ────────────────────────────────────────────────
class _PlaceOrderBar extends StatefulWidget {
  final _CheckoutData data;
  final CartViewModel cartVm;
  final ProfileViewModel profileVm;
  final CurrencyViewModel cVm;
  /// When true (cart-flow), [cartVm.clearCart] is called after a successful
  /// order. When false (Buy-Now flow), the cart is left untouched.
  final bool clearCartOnSuccess;

  const _PlaceOrderBar({
    required this.data,
    required this.cartVm,
    required this.profileVm,
    required this.cVm,
    this.clearCartOnSuccess = true,
  });

  @override
  State<_PlaceOrderBar> createState() => _PlaceOrderBarState();
}

class _PlaceOrderBarState extends State<_PlaceOrderBar> {
  bool _isLoading = false;

  Future<void> _handlePlaceOrder() async {
    final profileVm = widget.profileVm;
    final cartVm = widget.cartVm;

    if (profileVm.selectedAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add a shipping address before placing the order.',
              style: TextStyle(color: Colors.white)),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Snapshot the address at the time of placing (immutable record)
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
      // Use the pre-computed total and the resolved items list from _CheckoutData
      final orderId = await profileVm.placeOrder(
        widget.data.total,
        widget.data.items,
        paymentMethod: cartVm.selectedPaymentMethod['name'] ?? '',
        shippingAddress: shippingSnapshot,
      );

      // Only clear the cart in the cart-flow; Buy-Now leaves it intact.
      if (widget.clearCartOnSuccess) cartVm.clearCart();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order $orderId placed successfully! 🎉',
                style: const TextStyle(color: Colors.white)),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        context.go(AppRoutes.paymentSuccess);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to place order: $e',
                style: const TextStyle(color: Colors.white)),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cVm = widget.cVm;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Total price column
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Total', style: AppTextStyles.small),
              Text(cVm.formatPrice(widget.data.total),
                  style: AppTextStyles.heading3
                      .copyWith(color: AppColors.primary)),
            ],
          ),
          const SizedBox(width: 16),
          // Place Order button
          Expanded(
            child: SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handlePlaceOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white)),
                      )
                    : Text(
                        'Place Order',
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
