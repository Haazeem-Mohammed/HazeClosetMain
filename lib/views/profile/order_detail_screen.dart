import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../models/product_model.dart';
import '../../viewmodels/currency_viewmodel.dart';

class OrderDetailScreen extends StatelessWidget {
  final OrderModel order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Consumer<CurrencyViewModel>(
      builder: (_, cVm, __) {
        return Scaffold(
          backgroundColor: AppColors.white,
          appBar: _buildAppBar(context),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildOrderStatusHeader(order),
                const SizedBox(height: 24),
                _SectionHeader(title: 'Order Items (${order.totalItems})'),
                const SizedBox(height: 8),
                _OrderItemsList(order: order, cVm: cVm),
                const SizedBox(height: 24),
                _SectionHeader(title: 'Order Summary'),
                const SizedBox(height: 8),
                _OrderSummaryCard(order: order, cVm: cVm),
                const SizedBox(height: 24),
                _SectionHeader(title: 'Shipping Address'),
                const SizedBox(height: 8),
                _ShippingAddressCard(addressMap: order.shippingAddress),
                const SizedBox(height: 24),
                _SectionHeader(title: 'Payment Method'),
                const SizedBox(height: 8),
                _PaymentMethodCard(method: order.paymentMethod),
                const SizedBox(height: 32),
              ],
            ),
          ),
        );
      },
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.black),
        onPressed: () => context.pop(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Order Details', style: AppTextStyles.heading3),
          Text(order.orderId, style: AppTextStyles.small.copyWith(color: AppColors.textLight)),
        ],
      ),
    );
  }

  Widget _buildOrderStatusHeader(OrderModel order) {
    String monthName(int month) {
      const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return m[month - 1];
    }
    final d = order.orderDate;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.local_shipping_outlined, color: AppColors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status: ${order.status.toUpperCase()}',
                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Placed on ${d.day} ${monthName(d.month)} ${d.year}',
                  style: AppTextStyles.small.copyWith(color: AppColors.textDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderItemsList extends StatelessWidget {
  final OrderModel order;
  final CurrencyViewModel cVm;
  const _OrderItemsList({required this.order, required this.cVm});

  @override
  Widget build(BuildContext context) {
    if (order.items.isEmpty) {
      // Fallback for legacy orders without items
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.lightGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 60, height: 60,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.inventory_2_outlined, color: AppColors.grey),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(order.firstProductName, style: AppTextStyles.body),
            ),
            Text(cVm.formatPrice(order.totalAmount), style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: order.items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final itemMap = order.items[i];
        final String name = itemMap['name']?.toString() ?? 'Product';
        final String image = itemMap['image']?.toString() ?? '';
        final double price = (itemMap['price'] as num?)?.toDouble() ?? 0.0;
        final int qty = (itemMap['quantity'] as num?)?.toInt() ?? 1;
        final String? color = itemMap['selectedColor']?.toString();
        final String? size = itemMap['selectedSize']?.toString();

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 64,
                height: 64,
                child: CachedNetworkImage(
                  imageUrl: image.isNotEmpty ? image : 'https://via.placeholder.com/150',
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: AppColors.lightGrey),
                  errorWidget: (_, __, ___) => Container(color: AppColors.lightGrey, child: const Icon(Icons.image, color: AppColors.grey)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (color != null || size != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        [if (color != null) 'Color: $color', if (size != null) 'Size: $size'].join('  •  '),
                        style: AppTextStyles.small.copyWith(color: AppColors.textLight),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('×$qty', style: AppTextStyles.small.copyWith(color: AppColors.textLight)),
                const SizedBox(height: 4),
                Text(cVm.formatPrice(price), style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  final OrderModel order;
  final CurrencyViewModel cVm;
  const _OrderSummaryCard({required this.order, required this.cVm});

  @override
  Widget build(BuildContext context) {
    double subtotal = 0;
    for (var item in order.items) {
      double price = (item['price'] as num?)?.toDouble() ?? 0.0;
      int qty = (item['quantity'] as num?)?.toInt() ?? 1;
      subtotal += (price * qty);
    }
    double taxFee = subtotal * 0.029; // Hardcoded from CartViewModel for display consistency
    double shippingFee = 32.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Subtotal', style: AppTextStyles.bodyLight),
              Text(cVm.formatPrice(subtotal), style: AppTextStyles.body),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Shipping Fee', style: AppTextStyles.bodyLight),
              Text(cVm.formatPrice(shippingFee), style: AppTextStyles.body),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tax', style: AppTextStyles.bodyLight),
              Text(cVm.formatPrice(taxFee), style: AppTextStyles.body),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: AppColors.divider),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Amount', style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
              Text(cVm.formatPrice(order.totalAmount), style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShippingAddressCard extends StatelessWidget {
  final Map<String, dynamic> addressMap;
  const _ShippingAddressCard({required this.addressMap});

  @override
  Widget build(BuildContext context) {
    if (addressMap.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(border: Border.all(color: AppColors.divider), borderRadius: BorderRadius.circular(12)),
        child: Text('No address provided', style: AppTextStyles.bodyLight),
      );
    }
    final name = addressMap['name']?.toString() ?? '';
    final phone = addressMap['phone']?.toString() ?? '';
    final full = [
      addressMap['street'],
      addressMap['city'],
      addressMap['state'],
      addressMap['country']
    ].where((e) => e != null && e.toString().trim().isNotEmpty).join(', ');

    return Container(
      padding: const EdgeInsets.all(16),
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.person_outline, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(name, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.phone_outlined, size: 16, color: AppColors.grey),
            const SizedBox(width: 8),
            Text(phone, style: AppTextStyles.small),
          ]),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined, size: 16, color: AppColors.grey),
              const SizedBox(width: 8),
              Expanded(child: Text(full, style: AppTextStyles.small.copyWith(color: AppColors.textLight))),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  final String method;
  const _PaymentMethodCard({required this.method});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.divider),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.payment, color: AppColors.primary),
          const SizedBox(width: 12),
          Text(method.isEmpty ? 'Cash on Delivery' : method, style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: AppTextStyles.heading4.copyWith(fontWeight: FontWeight.w700),
  );
}
