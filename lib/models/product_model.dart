
class ProductModel {
  final String id;
  final String name;
  final String brand;
  final String brandLogo;
  final String image;
  final List<String> images;
  final double price;
  final double? originalPrice;
  final int? discountPercent;
  final bool inStock;
  final bool isVerified;
  final String? description;
  final List<String>? colors;
  final List<String>? sizes;
  final String category;
  bool isWishlisted;

  ProductModel({
    required this.id,
    required this.name,
    required this.brand,
    this.brandLogo = '',
    required this.image,
    this.images = const [],
    required this.price,
    this.originalPrice,
    this.discountPercent,
    this.inStock = true,
    this.isVerified = true,
    this.description,
    this.colors,
    this.sizes,
    required this.category,
    this.isWishlisted = false,
  });

  static List<String> _parseList(dynamic data) {
    if (data == null) return [];
    if (data is String) return [data.trim()];
    if (data is Iterable) return List<String>.from(data);
    return [];
  }

  factory ProductModel.fromJson(Map<String, dynamic> json, String documentId) {
    return ProductModel(
      id: documentId,
      name: json['name'] as String? ?? 'Unknown Product',
      brand: json['brand'] as String? ?? '',
      brandLogo: json['brandLogo'] as String? ?? '',
      image: (json['imageUrl'] as String?) ?? (json['image'] as String?) ?? '',
      images: _parseList(json['images']),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      originalPrice: (json['originalPrice'] as num?)?.toDouble(),
      discountPercent: json['discountPercent'] as int?,
      inStock: json['inStock'] as bool? ?? true,
      isVerified: json['isVerified'] as bool? ?? true,
      description: json['description'] as String?,
      colors: _parseList(json['colors']),
      sizes: _parseList(json['sizes']),
      category: json['category'] as String? ?? '',
      isWishlisted: false, // Local state, not synced
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'brand': brand,
      'brandLogo': brandLogo,
      'imageUrl': image,
      'images': images,
      'price': price,
      'originalPrice': originalPrice,
      'discountPercent': discountPercent,
      'inStock': inStock,
      'isVerified': isVerified,
      'description': description,
      'colors': colors,
      'sizes': sizes,
      'category': category,
    };
  }
}

class CartItemModel {
  final ProductModel product;
  int quantity;
  String? selectedColor;
  String? selectedSize;

  CartItemModel({
    required this.product,
    this.quantity = 1,
    this.selectedColor,
    this.selectedSize,
  });

  double get totalPrice => product.price * quantity;

  factory CartItemModel.fromJson(Map<String, dynamic> json, ProductModel product) {
    return CartItemModel(
      product: product,
      quantity: json['quantity'] as int,
      selectedColor: json['selectedColor'] as String?,
      selectedSize: json['selectedSize'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': product.id,
      'quantity': quantity,
      'selectedColor': selectedColor,
      'selectedSize': selectedSize,
    };
  }
}

class AddressModel {
  final String id;
  final String name;
  final String phone;
  final String street;
  final String city;
  final String state;
  final String postalCode;
  final String country;
  bool isSelected;

  AddressModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.street,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
    this.isSelected = false,
  });

  factory AddressModel.fromJson(Map<String, dynamic> json) {
    return AddressModel(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      street: json['street'] as String,
      city: json['city'] as String,
      state: json['state'] as String,
      postalCode: json['postalCode'] as String,
      country: json['country'] as String,
      isSelected: json['isSelected'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'street': street,
      'city': city,
      'state': state,
      'postalCode': postalCode,
      'country': country,
      'isSelected': isSelected,
    };
  }

  String get fullAddress => '$street, $city, $country';
}

/// Full order model matching the Firestore schema written by [OrderService].
/// Fields:
///  - [orderId]        — readable order ID, e.g. "ORD-1713260000000"
///  - [userId]         — Firebase Auth UID of the buyer
///  - [items]          — list of ordered products (snapshot at order time)
///  - [totalAmount]    — full total including shipping & tax
///  - [status]         — lifecycle: "pending" → "processing" → "shipped" → "delivered"
///  - [paymentMethod]  — chosen payment label
///  - [shippingAddress]— address snapshot map
class OrderModel {
  final String id;                          // document ID == orderId
  final String orderId;                     // readable order reference
  final String userId;                      // Firebase Auth UID
  final String status;                      // 'pending', 'processing', 'shipped', 'delivered'
  final DateTime orderDate;
  final DateTime deliveryDate;
  final double totalAmount;                 // canonical total field
  final List<Map<String, dynamic>> items;   // [{productId, name, image, price, quantity, …}]
  final String paymentMethod;
  final Map<String, dynamic> shippingAddress;

  // ── Convenience display helpers (derived from items) ──────────────────────
  String get firstProductName =>
      items.isNotEmpty ? (items.first['name'] as String? ?? 'Custom Order') : 'Custom Order';
  String get firstProductImage =>
      items.isNotEmpty ? (items.first['image'] as String? ?? '') : '';
  int get totalItems =>
      items.fold(0, (acc, item) => acc + ((item['quantity'] as int?) ?? 1));

  // ── Legacy alias so ProfileViewModel.placeOrder still compiles ────────────
  double get total => totalAmount;

  OrderModel({
    required this.id,
    required this.orderId,
    required this.userId,
    required this.status,
    required this.orderDate,
    required this.deliveryDate,
    required this.totalAmount,
    this.items = const [],
    this.paymentMethod = '',
    this.shippingAddress = const {},
  });

  /// Works with both the OLD schema (stored by ProfileViewModel) and the
  /// NEW schema written by [OrderService]. Fields absent in old docs default
  /// to sensible values so existing order history still loads.
  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final totalAmount = (json['totalAmount'] as num? ?? json['total'] as num? ?? 0).toDouble();

    // 'deliveryDate' may be missing in docs created by OrderService
    DateTime deliveryDate;
    try {
      deliveryDate = json['deliveryDate'] != null
          ? DateTime.parse(json['deliveryDate'] as String)
          : DateTime.now().add(const Duration(days: 4));
    } catch (_) {
      deliveryDate = DateTime.now().add(const Duration(days: 4));
    }

    // 'orderDate' — written as ISO-8601 string by both old and new code
    DateTime orderDate;
    try {
      orderDate = json['orderDate'] != null
          ? DateTime.parse(json['orderDate'] as String)
          : DateTime.now();
    } catch (_) {
      orderDate = DateTime.now();
    }

    final rawItems = json['items'];
    final List<Map<String, dynamic>> items = rawItems is List
        ? rawItems.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : [];

    final rawAddress = json['shippingAddress'];
    final shippingAddress = rawAddress is Map
        ? Map<String, dynamic>.from(rawAddress)
        : <String, dynamic>{};

    return OrderModel(
      id: (json['id'] as String?) ?? (json['orderId'] as String? ?? ''),
      orderId: json['orderId'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      orderDate: orderDate,
      deliveryDate: deliveryDate,
      totalAmount: totalAmount,
      items: items,
      paymentMethod: json['paymentMethod'] as String? ?? '',
      shippingAddress: shippingAddress,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'userId': userId,
      'status': status,
      'orderDate': orderDate.toIso8601String(),
      'deliveryDate': deliveryDate.toIso8601String(),
      'totalAmount': totalAmount,
      // Legacy keys kept for backward compat with SharedPrefs cache
      'total': totalAmount,
      'firstProductName': firstProductName,
      'firstProductImage': firstProductImage,
      'totalItems': totalItems,
      'items': items,
      'paymentMethod': paymentMethod,
      'shippingAddress': shippingAddress,
    };
  }
}

class BrandModel {
  final String id;
  final String name;
  final String logo;
  final int productCount;
  final List<ProductModel> products;

  BrandModel({
    required this.id,
    required this.name,
    required this.logo,
    required this.productCount,
    this.products = const [],
  });
}
