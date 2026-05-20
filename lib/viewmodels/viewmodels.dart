import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '../models/product_model.dart';
import '../core/services/firebase_auth_service.dart';
import '../core/services/order_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';


// ─── Navigation ViewModel ──────────────────────────────────────────
class NavigationViewModel extends ChangeNotifier {
  int _currentIndex = 0;
  int get currentIndex => _currentIndex;
  void setCurrentIndex(int index) {
    _currentIndex = index;
    notifyListeners();
  }
}

class AuthViewModel extends ChangeNotifier {
  final SharedPreferences _prefs;
  final FirebaseAuthService _authService = FirebaseAuthService();
  bool _isLoading = false;
  bool _rememberMe = false;
  bool _agreedToTerms = true;
  bool _obscurePassword = true;
  bool _isLoggedIn = false;

  AuthViewModel(this._prefs) {
    _isLoggedIn = _prefs.getBool('isLoggedIn') ?? false;
    _rememberMe = _prefs.getBool('rememberMe') ?? false;
    
    // Listen to Firebase Auth state
    _authService.authStateChanges.listen((user) {
      if (user != null) {
        _isLoggedIn = true;
        _prefs.setBool('isLoggedIn', true);
      } else {
        _isLoggedIn = false;
        _prefs.setBool('isLoggedIn', false);
      }
      notifyListeners();
    });
  }

  bool get isLoading => _isLoading;
  bool get rememberMe => _rememberMe;
  bool get agreedToTerms => _agreedToTerms;
  bool get obscurePassword => _obscurePassword;
  bool get isLoggedIn => _isLoggedIn;
  bool get hasSeenOnboarding => _prefs.getBool('hasSeenOnboarding') ?? false;

  String get savedEmail => _prefs.getString('savedEmail') ?? '';
  String get savedPassword => _prefs.getString('savedPassword') ?? '';

  void completeOnboarding() {
    _prefs.setBool('hasSeenOnboarding', true);
    notifyListeners();
  }

  void toggleRememberMe() {
    _rememberMe = !_rememberMe;
    _prefs.setBool('rememberMe', _rememberMe);
    notifyListeners();
  }

  void toggleAgreedToTerms() {
    _agreedToTerms = !_agreedToTerms;
    notifyListeners();
  }

  void toggleObscurePassword() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _authService.signInWithEmailAndPassword(email, password);
      
      if (_rememberMe) {
        await _prefs.setString('savedEmail', email);
        await _prefs.setString('savedPassword', password);
      } else {
        await _prefs.remove('savedEmail');
        await _prefs.remove('savedPassword');
      }
      
      return true;
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    notifyListeners();
    try {
      final user = await _authService.signInWithGoogle();
      if (user != null) {
          final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
          if (!doc.exists) {
              List<String> names = (user.displayName ?? '').split(' ');
              String first = names.isNotEmpty ? names.first : 'User';
              String last = names.length > 1 ? names.sublist(1).join(' ') : '';
              
              await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
                 'firstName': first,
                 'lastName': last,
                 'email': user.email ?? '',
                 'phone': user.phoneNumber ?? '',
                 'createdAt': FieldValue.serverTimestamp(),
              });
          }
      }
      return user != null;
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }



  Future<bool> createAccount(String firstName, String lastName, String email,
      String phone, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      // 1. Sign up FIRST to get the Auth Token and UID
      // This is required to pass the Firestore security rules.
      await _authService.signUpWithEmailAndPassword(email, password);
      
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
          // 2. Generate a unique username securely without querying the entire users collection
          String baseUsername = email.split('@').first.toLowerCase();
          String username = '$baseUsername${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';

          // 3. Save user data to Firestore
          // Now that we are authenticated, this write will succeed
          await FirebaseFirestore.instance.collection('users').doc(uid).set({
             'firstName': firstName,
             'lastName': lastName,
             'email': email,
             'phone': phone,
             'username': username,
             'createdAt': FieldValue.serverTimestamp(),
          });
      }
      
      // Auto-send verification email
      await _authService.sendEmailVerification();
      
      return true;
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> forgotPassword(String email) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _authService.sendPasswordResetEmail(email);
      return true;
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> logOut() async {
    await _authService.signOut();
  }

  Future<void> sendVerificationEmail() async {
    await _authService.sendEmailVerification();
  }

  Future<bool> checkEmailVerified() async {
    return await _authService.isEmailVerified();
  }

  Future<void> deleteAccount() async {
    _isLoading = true;
    notifyListeners();
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      
      // 1. Delete the actual Auth Record First (to clear security check)
      await _authService.deleteAccount();
      
      if (uid != null) {
         // 2. Delete Profile Photo from Cloud Storage (If exists)
         try {
             await FirebaseStorage.instance.ref().child('profiles/$uid.jpg').delete();
         } catch (_) {}
         
         // 3. Delete Firestore User Data
         await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      }
      
      // 4. Clear local prefs
      await _prefs.clear();
      
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
         throw Exception('For security reasons, please log out and log back in before deleting your account.');
      }
      throw Exception(e.message ?? 'Failed to delete account');
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

// ─── Home ViewModel ───────────────────────────────────────────────
class HomeViewModel extends ChangeNotifier {
  List<ProductModel> _products = [];
  List<String> _categories = [];
  int _currentBanner = 0;
  String _searchQuery = '';
  bool _isLoading = true;

  DocumentSnapshot? _lastDocument;
  bool _isLoadingMore = false;
  bool _hasMoreData = true;
  
  HomeViewModel() {
    fetchData();
  }

  Future<void> fetchData({bool forceNetwork = false}) async {
    _isLoading = true;
    _hasMoreData = true;
    _lastDocument = null;
    notifyListeners();

    // When forceNetwork is true (e.g. after reconnection), bypass Firestore's
    // local-persistence cache so stale offline data is never surfaced.
    final getOpts = forceNetwork
        ? const GetOptions(source: Source.server)
        : const GetOptions(source: Source.serverAndCache);

    try {
      final db = FirebaseFirestore.instance;
      
      // Fetch Categories and Products in PARALLEL for maximum speed
      final results = await Future.wait([
        db.collection('categories').get(getOpts),
        db.collection('products').limit(10).get(getOpts),
      ]);

      final catsSnapshot = results[0] as QuerySnapshot;
      final prodsSnapshot = results[1] as QuerySnapshot;

      _categories = catsSnapshot.docs.map((doc) => doc['name'] as String).toList();
      
      final parsedProducts = <ProductModel>[];
      for (var doc in prodsSnapshot.docs) {
        try {
          parsedProducts.add(ProductModel.fromJson(doc.data() as Map<String, dynamic>, doc.id));
        } catch (e) {
          debugPrint("Failed to parse product ${doc.id}: $e");
        }
      }
      _products = parsedProducts;
      
      if (prodsSnapshot.docs.isNotEmpty) {
        _lastDocument = prodsSnapshot.docs.last;
      }
      
      if (prodsSnapshot.docs.length < 10) {
        _hasMoreData = false;
      }
      
    } catch (e) {
      debugPrint("Error fetching home data: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchMoreProducts() async {
    if (!_hasMoreData || _isLoadingMore || _isLoading || _searchQuery.isNotEmpty) return;
    
    _isLoadingMore = true;
    notifyListeners();
    
    try {
      final db = FirebaseFirestore.instance;
      final prodsSnapshot = await db.collection('products').startAfterDocument(_lastDocument!).limit(10).get();
      
      if (prodsSnapshot.docs.isEmpty) {
        _hasMoreData = false;
      } else {
        _lastDocument = prodsSnapshot.docs.last;
        final newProducts = <ProductModel>[];
        for (var doc in prodsSnapshot.docs) {
          try {
            newProducts.add(ProductModel.fromJson(doc.data(), doc.id));
          } catch (e) {
            // ignore bad doc
          }
        }
        _products.addAll(newProducts);
        
        if (prodsSnapshot.docs.length < 10) {
          _hasMoreData = false;
        }
      }
    } catch (e) {
      debugPrint("Error fetching more products: $e");
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  List<ProductModel> get products => _products;
  List<String> get categories => _categories;
  int get currentBanner => _currentBanner;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMoreData => _hasMoreData;

  List<ProductModel> get filteredProducts => _searchQuery.isEmpty
      ? _products
      : _products
          .where(
              (p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();

  void setBanner(int index) {
    _currentBanner = index;
    notifyListeners();
  }

  void setSearch(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  List<ProductModel> getByCategory(String category) =>
      _products.where((p) => p.category == category).toList();
}

// ─── Cart ViewModel ───────────────────────────────────────────────
class CartViewModel extends ChangeNotifier {
  final SharedPreferences _prefs;
  List<CartItemModel> _items = [];
  final double _shippingFee = 32.0;
  final double _taxRate = 0.029;
  bool _isCartLoading = true;

  /// True while [loadCart] is in progress (Firestore / SharedPrefs fetch).
  bool get isCartLoading => _isCartLoading;

  CartViewModel(this._prefs) {
    loadCart();
    
    // Sync local cart to Firestore when a user signs in
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _syncLocalCartToFirestore(user.uid);
      } else {
        _items.clear();
        notifyListeners();
      }
    });
  }

  Future<void> _syncLocalCartToFirestore(String uid) async {
    if (_items.isEmpty) {
      await loadCart();
      return;
    }

    try {
      final batch = FirebaseFirestore.instance.batch();
      final cartRef = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('cart');
      for (var item in _items) {
        batch.set(cartRef.doc(_getCartItemId(item)), item.toJson());
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Cart sync error: $e');
    }
    
    await loadCart();
  }

  String _getCartItemId(CartItemModel item) {
    return '${item.product.id}_${item.selectedColor ?? ''}_${item.selectedSize ?? ''}';
  }

  Future<void> loadCart() async {
    _isCartLoading = true;
    notifyListeners();

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('cart')
            .get();
        _items.clear();

        // ── Parallel product fetches (all at once, not one-by-one) ─────
        if (snap.docs.isNotEmpty) {
          final cartDocs = snap.docs.map((d) => d.data()).toList();
          final productFutures = cartDocs.map((j) =>
              FirebaseFirestore.instance
                  .collection('products')
                  .doc(j['productId'] as String)
                  .get());
          final productSnaps = await Future.wait(productFutures);

          for (int i = 0; i < cartDocs.length; i++) {
            final ps = productSnaps[i];
            if (ps.exists) {
              final product = ProductModel.fromJson(ps.data()!, ps.id);
              _items.add(CartItemModel.fromJson(cartDocs[i], product));
            }
          }
        }
        _isCartLoading = false;
        notifyListeners();
        return;
      } catch (e) {
        debugPrint('Cart load error: $e');
      }
    }

    // ── SharedPrefs fallback ─────────────────────────────────────────
    final list = _prefs.getStringList('cart');
    if (list != null && list.isNotEmpty) {
      final decodedList = list
          .map((s) => jsonDecode(s) as Map<String, dynamic>)
          .toList();

      final productFutures = decodedList.map((j) =>
          FirebaseFirestore.instance
              .collection('products')
              .doc(j['productId'] as String)
              .get());

      final productSnaps = await Future.wait(
          productFutures, eagerError: false);

      final loadedItems = <CartItemModel>[];
      for (int i = 0; i < decodedList.length; i++) {
        try {
          final ps = productSnaps[i];
          if (ps.exists) {
            final product = ProductModel.fromJson(ps.data()!, ps.id);
            loadedItems.add(CartItemModel.fromJson(decodedList[i], product));
          }
        } catch (_) {}
      }
      _items = loadedItems;
    }
    _isCartLoading = false;
    notifyListeners();
  }

  // Made async so batch.commit errors are not silently swallowed.
  Future<void> _saveCart() async {
    final list = _items.map((i) => jsonEncode(i.toJson())).toList();
    _prefs.setStringList('cart', list);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        final batch = FirebaseFirestore.instance.batch();
        final cartRef = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('cart');
        for (var item in _items) {
          batch.set(cartRef.doc(_getCartItemId(item)), item.toJson());
        }
        await batch.commit(); // ← was missing await; errors now surfaced
      } catch (e) {
        debugPrint('Cart save error: $e');
      }
    }
  }

  Future<void> _removeItemFromFirestore(CartItemModel item) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('cart')
          .doc(_getCartItemId(item))
          .delete();
    }
  }

  List<CartItemModel> get items => _items;
  int get itemCount => _items.length;

  double get subtotal => _items.fold(0, (acc, item) => acc + item.totalPrice);
  /// Tax and shipping are only applicable when there are actual items in cart.
  double get taxFee => subtotal > 0 ? subtotal * _taxRate : 0.0;
  double get shippingFee => subtotal > 0 ? _shippingFee : 0.0;
  double get total => subtotal + shippingFee + taxFee;

  bool addToCart(ProductModel product, {String? color, String? size, int quantity = 1}) {
    final existing = _items
        .where((i) =>
            i.product.id == product.id &&
            i.selectedColor == color &&
            i.selectedSize == size)
        .firstOrNull;
    if (existing != null) {
      return false; // Already in cart, do not increase quantity
    } else {
      _items.add(CartItemModel(
          product: product, quantity: quantity, selectedColor: color, selectedSize: size));
      _saveCart();
      notifyListeners();
      return true; // Added successfully
    }
  }

  void removeFromCart(CartItemModel item) {
    _items.remove(item);
    _removeItemFromFirestore(item);
    _saveCart();
    notifyListeners();
  }

  void incrementQuantity(CartItemModel item) {
    item.quantity++;
    _saveCart();
    notifyListeners();
  }

  void decrementQuantity(CartItemModel item) {
    if (item.quantity > 1) {
      item.quantity--;
    } else {
      _items.remove(item);
      _removeItemFromFirestore(item);
    }
    _saveCart();
    notifyListeners();
  }

  void updateCartItem(CartItemModel item, {String? color, String? size}) {
    _removeItemFromFirestore(item);
    item.selectedColor = color;
    item.selectedSize = size;
    _consolidateCartLocally();
    _saveCart();
    notifyListeners();
  }

  void _consolidateCartLocally() {
    final Map<String, CartItemModel> consolidated = {};
    for (var item in _items) {
      final key = _getCartItemId(item);
      if (consolidated.containsKey(key)) {
        consolidated[key]!.quantity += item.quantity;
      } else {
        consolidated[key] = item;
      }
    }
    _items = consolidated.values.toList();
  }

  void clearCart() {
    _items.clear();
    _saveCart();
    notifyListeners();
  }


  Map<String, String> _selectedPaymentMethod = {
    'name': 'Master Card',
    'image': 'assets/icons/payment_methods/master-card.png',
  };

  Map<String, String> get selectedPaymentMethod => _selectedPaymentMethod;

  void selectPaymentMethod(Map<String, String> method) {
    _selectedPaymentMethod = method;
    notifyListeners();
  }
}

// ─── Wishlist ViewModel ───────────────────────────────────────────
class WishlistViewModel extends ChangeNotifier {
  final SharedPreferences _prefs;
  final List<ProductModel> _items = [];
  bool _isLoading = true;

  bool get isLoading => _isLoading;

  WishlistViewModel(this._prefs) {
    loadWishlist();
  }

  Future<void> loadWishlist() async {
    _isLoading = true;
    notifyListeners();
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid != null) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('wishlist')
            .get();
        _items.clear();

        // ── Parallel product fetches ────────────────────────────────
        if (snap.docs.isNotEmpty) {
          final productFutures = snap.docs.map((doc) =>
              FirebaseFirestore.instance
                  .collection('products')
                  .doc(doc.id)
                  .get());
          final productSnaps = await Future.wait(productFutures);

          for (final ps in productSnaps) {
            if (ps.exists) {
              final p = ProductModel.fromJson(ps.data()!, ps.id);
              p.isWishlisted = true;
              _items.add(p);
            }
          }
        }
        _isLoading = false;
        notifyListeners();
        return;
      } catch (e) {
        debugPrint('Wishlist load error: $e');
        _isLoading = false;
        notifyListeners();
      }
    }

    // ── SharedPrefs fallback ─────────────────────────────────────────
    final list = _prefs.getStringList('wishlist');
    if (list != null && list.isNotEmpty) {
      final productFutures = list.map((id) =>
          FirebaseFirestore.instance.collection('products').doc(id).get());
      final productSnaps = await Future.wait(
          productFutures, eagerError: false);

      final loadedItems = <ProductModel>[];
      for (final ps in productSnaps) {
        try {
          if (ps.exists) {
            final p = ProductModel.fromJson(ps.data()!, ps.id);
            p.isWishlisted = true;
            loadedItems.add(p);
          }
        } catch (_) {}
      }
      _items
        ..clear()
        ..addAll(loadedItems);
    }
    _isLoading = false;
    notifyListeners();
  }

  void _saveWishlist() {
    _prefs.setStringList('wishlist', _items.map((p) => p.id).toList());
  }

  List<ProductModel> get items => _items;

  void toggleWishlist(ProductModel product) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final exists = _items.any((p) => p.id == product.id);
    if (exists) {
      _items.removeWhere((p) => p.id == product.id);
      product.isWishlisted = false;
      if (uid != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).collection('wishlist').doc(product.id).delete();
      }
    } else {
      _items.add(product);
      product.isWishlisted = true;
      if (uid != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).collection('wishlist').doc(product.id).set({'addedAt': DateTime.now().toIso8601String()});
      }
    }
    _saveWishlist();
    notifyListeners();
  }

  bool isWishlisted(String productId) => _items.any((p) => p.id == productId);

  void clearWishlist() {
    _items.clear();
    _saveWishlist();
    notifyListeners();
  }
}

// ─── Product ViewModel ────────────────────────────────────────────
class ProductViewModel extends ChangeNotifier {
  String? _selectedColor;
  String? _selectedSize;
  int _quantity = 1;

  String? get selectedColor => _selectedColor;
  String? get selectedSize => _selectedSize;
  int get quantity => _quantity;

  void selectColor(String color) {
    _selectedColor = color;
    notifyListeners();
  }

  void selectSize(String size) {
    _selectedSize = size;
    notifyListeners();
  }

  void increment() {
    _quantity++;
    notifyListeners();
  }

  void decrement() {
    if (_quantity > 1) {
      _quantity--;
      notifyListeners();
    }
  }

  void reset() {
    _selectedColor = null;
    _selectedSize = null;
    _quantity = 1;
    notifyListeners();
  }
}

// ─── Profile ViewModel ────────────────────────────────────────────
class ProfileViewModel extends ChangeNotifier {
  final SharedPreferences _prefs;
  String _firstName = 'User';
  String _lastName = '';
  String _email = '';
  String _phone = '';
  String _username = '';
  String _userId = '';
  String _gender = 'Male';
  List<AddressModel> _addresses = [];
  List<OrderModel> _orders = [];
  int _selectedAddressIndex = 0;
  String? _profileImagePath;
  bool _isUploadingImage = false;
  bool _isLoading = true;

  bool get isLoading => _isLoading;

  ProfileViewModel(this._prefs) {
    loadProfile();
  }

  bool get isUploadingImage => _isUploadingImage;

  Future<void> loadProfile() async {
    _isLoading = true;
    notifyListeners();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _email = user.email ?? _email;
      _userId = user.uid;
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists) {
           final data = doc.data()!;
           _firstName = data['firstName'] ?? _firstName;
           _lastName = data['lastName'] ?? _lastName;
           _phone = data['phone'] ?? _phone;
           _username = data['username'] ?? _username;
           _gender = data['gender'] ?? _gender;
           _profileImagePath = data['profileImagePath'];
        } else {
           if (user.displayName != null && user.displayName!.isNotEmpty) {
             List<String> names = user.displayName!.split(' ');
             _firstName = names.first;
             _lastName = names.length > 1 ? names.sublist(1).join(' ') : '';
           }
        }
        
        final addrSnap = await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('addresses').get();
        if (addrSnap.docs.isNotEmpty) {
           _addresses = addrSnap.docs.map((d) => AddressModel.fromJson(d.data())).toList();
        } else {
           _addresses = [];
        }

        final orderSnap = await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('orders').get();
        if (orderSnap.docs.isNotEmpty) {
           _orders = orderSnap.docs.map((d) => OrderModel.fromJson(d.data())).toList();
        } else {
           _orders = [];
        }
        
        _selectedAddressIndex = _prefs.getInt('selectedAddressIndex') ?? 0;
        _isLoading = false;
        notifyListeners();
        return;
      } catch (e) {
        debugPrint("Error fetching profile: $e");
      }
    }

    _firstName = _prefs.getString('firstName') ?? 'User';
    _lastName = _prefs.getString('lastName') ?? '';
    _email = _prefs.getString('email') ?? '';
    _phone = _prefs.getString('phone') ?? '';
    _username = _prefs.getString('username') ?? '';
    _gender = _prefs.getString('gender') ?? 'Male';
    _profileImagePath = _prefs.getString('profileImagePath');

    final addrs = _prefs.getStringList('addresses');
    if (addrs != null && addrs.isNotEmpty) {
      _addresses = addrs.map((str) => AddressModel.fromJson(jsonDecode(str) as Map<String, dynamic>)).toList();
    } else {
      _addresses = [];
    }
    final ordersJson = _prefs.getStringList('orders');
    if (ordersJson != null && ordersJson.isNotEmpty) {
      _orders = ordersJson.map((str) => OrderModel.fromJson(jsonDecode(str) as Map<String, dynamic>)).toList();
    } else {
      _orders = [];
    }

    _selectedAddressIndex = _prefs.getInt('selectedAddressIndex') ?? 0;
    _isLoading = false;
    notifyListeners();
  }

  void _saveProfileField(String key, String val) {
    _prefs.setString(key, val);
    
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      FirebaseFirestore.instance.collection('users').doc(uid).set({key: val}, SetOptions(merge: true));
    }
  }

  Future<void> _saveAddresses() async {
    final list = _addresses.map((a) => jsonEncode(a.toJson())).toList();
    _prefs.setStringList('addresses', list);
    _prefs.setInt('selectedAddressIndex', _selectedAddressIndex);
    
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        final batch = FirebaseFirestore.instance.batch();
        final ref = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('addresses');
        for (var addr in _addresses) {
          batch.set(ref.doc(addr.id), addr.toJson());
        }
        await batch.commit(); // ← await added, matches _saveCart fix
      } catch (e) {
        debugPrint('Address save error: $e');
      }
    }
  }

  void _saveOrders() {
    final list = _orders.map((o) => jsonEncode(o.toJson())).toList();
    _prefs.setStringList('orders', list);
  }

  /// Places an order by:
  ///  1. Calling [OrderService.placeOrder] which writes to the top-level
  ///     "orders" collection AND mirrors under "users/{uid}/orders".
  ///  2. Creating a local [OrderModel] for immediate UI feedback.
  ///  3. Persisting to SharedPrefs as a cache.
  Future<String?> placeOrder(
    double totalAmount,
    List<CartItemModel> cartItems, {
    String paymentMethod = '',
    Map<String, dynamic>? shippingAddress,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    try {
      // 1. Write to Firestore via OrderService
      final orderId = await OrderService.placeOrder(
        cartItems: cartItems,
        totalAmount: totalAmount,
        paymentMethod: paymentMethod,
        shippingAddress: shippingAddress,
      );

      // 2. Build local OrderModel for instant UI update
      final itemsPayload = cartItems.map((item) => {
        'productId':     item.product.id,
        'name':          item.product.name,
        'brand':         item.product.brand,
        'image':         item.product.image,
        'price':         item.product.price,
        'quantity':      item.quantity,
        'selectedColor': item.selectedColor,
        'selectedSize':  item.selectedSize,
        'itemTotal':     item.totalPrice,
      }).toList();

      final newOrder = OrderModel(
        id: orderId,
        orderId: orderId,
        userId: uid,
        status: 'pending',
        orderDate: DateTime.now(),
        deliveryDate: DateTime.now().add(const Duration(days: 4)),
        totalAmount: totalAmount,
        items: itemsPayload,
        paymentMethod: paymentMethod,
        shippingAddress: shippingAddress ?? {},
      );

      _orders.insert(0, newOrder);
      _saveOrders();
      notifyListeners();
      return orderId;
    } catch (e) {
      debugPrint('placeOrder error: \$e');
      rethrow;
    }
  }

  String get firstName => _firstName;
  String get lastName => _lastName;
  String get fullName => '$_firstName $_lastName';
  String get email => _email;
  String get phone => _phone;
  String get username => _username;
  String get userId => _userId;
  String get gender => _gender;
  List<AddressModel> get addresses => _addresses;
  List<OrderModel> get orders => _orders;
  AddressModel? get selectedAddress => (_addresses.isNotEmpty && _selectedAddressIndex >= 0 && _selectedAddressIndex < _addresses.length) ? _addresses[_selectedAddressIndex] : null;
  String? get profileImagePath => _profileImagePath;

  Future<void> updateProfileImage(XFile pickedFile) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    // ── Guest / unauthenticated: store the local file path only ────────────
    if (uid == null) {
      _profileImagePath = pickedFile.path;
      _saveProfileField('profileImagePath', pickedFile.path);
      notifyListeners();
      return;
    }

    _isUploadingImage = true;
    notifyListeners();

    try {
      // 1. Read compressed bytes from the already-compressed XFile
      //    (the picker was called with imageQuality:40, maxWidth/Height:400)
      final bytes = await pickedFile.readAsBytes();

      // 2. Upload to Firebase Storage — overwrites any previous file cleanly
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profiles/$uid.jpg');

      await storageRef.putData(
        bytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      // 3. Fetch the public HTTPS download URL
      final downloadUrl = await storageRef.getDownloadURL();

      // 4. Persist URL to Firestore (tiny string, not a huge Base64 blob)
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'profileImagePath': downloadUrl}, SetOptions(merge: true));

      // 5. Cache the URL locally so the profile renders instantly on restart
      _profileImagePath = downloadUrl;
      _prefs.setString('profileImagePath', downloadUrl);

      debugPrint('✅ Profile image uploaded to Firebase Storage: $downloadUrl');
    } on FirebaseException catch (e) {
      debugPrint('🔥 Storage upload error [${e.code}]: ${e.message}');
      rethrow; // UI receives the error and can show a SnackBar
    } catch (e) {
      debugPrint('🔥 Unexpected profile image error: $e');
      rethrow;
    } finally {
      _isUploadingImage = false;
      notifyListeners();
    }
  }

  void updateName(String first, String last) {
    _firstName = first;
    _lastName = last;
    _saveProfileField('firstName', first);
    _saveProfileField('lastName', last);
    notifyListeners();
  }

  Future<bool> updateUsername(String username) async {
    final lowerUsername = username.toLowerCase();
    
    // Check if another user has this username
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('username', isEqualTo: lowerUsername)
        .get();
        
    if (snapshot.docs.isNotEmpty && snapshot.docs.first.id != FirebaseAuth.instance.currentUser?.uid) {
      return false; // Username already taken
    }

    _username = username;
    _saveProfileField('username', username);
    notifyListeners();
    return true;
  }

  void updateEmail(String email) {
    _email = email;
    _saveProfileField('email', email);
    notifyListeners();
  }

  void updatePhone(String phone) {
    _phone = phone;
    _saveProfileField('phone', phone);
    notifyListeners();
  }

  void updateGender(String gender) {
    _gender = gender;
    _saveProfileField('gender', gender);
    notifyListeners();
  }

  void selectAddress(int index) {
    for (int i = 0; i < _addresses.length; i++) {
      _addresses[i].isSelected = i == index;
    }
    _selectedAddressIndex = index;
    _saveAddresses();
    notifyListeners();
  }

  void addAddress(AddressModel address) {
    _addresses.add(address);
    _saveAddresses();
    notifyListeners();
  }

  void updateAddress(AddressModel address) {
    final index = _addresses.indexWhere((a) => a.id == address.id);
    if (index != -1) {
      _addresses[index] = address;
      _saveAddresses();
      notifyListeners();
    }
  }

  void removeAddress(String id) {
    _addresses.removeWhere((a) => a.id == id);
    if (_selectedAddressIndex >= _addresses.length) {
      _selectedAddressIndex = _addresses.isNotEmpty ? 0 : -1;
      if (_addresses.isNotEmpty) {
        _addresses[0].isSelected = true;
      }
    }
    _saveAddresses();
    
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      FirebaseFirestore.instance.collection('users').doc(uid).collection('addresses').doc(id).delete();
    }
    notifyListeners();
  }

  void clearProfile() {
    _firstName = '';
    _lastName = '';
    _email = '';
    _phone = '';
    _username = '';
    _userId = '';
    _gender = '';
    _profileImagePath = null;
    _addresses.clear();
    _orders.clear();
    notifyListeners();
  }
}

// ─── Store ViewModel ──────────────────────────────────────────────
class StoreViewModel extends ChangeNotifier {
  List<BrandModel> _brands = [];
  List<String> _categories = [];
  List<ProductModel> _allProducts = [];
  String _selectedCategory = 'Sports';
  String _searchQuery = '';
  bool _isLoading = true;
  
  StoreViewModel() {
    fetchData();
  }

  Future<void> fetchData({bool forceNetwork = false}) async {
    _isLoading = true;
    notifyListeners();

    // When forceNetwork is true (e.g. after reconnection), bypass Firestore's
    // local-persistence cache so stale offline data is never surfaced.
    final getOpts = forceNetwork
        ? const GetOptions(source: Source.server)
        : const GetOptions(source: Source.serverAndCache);

    try {
      final db = FirebaseFirestore.instance;
      
      // Fetch Brands, Categories, and Products in PARALLEL for maximum speed
      final results = await Future.wait([
        db.collection('brands').get(getOpts),
        db.collection('categories').get(getOpts),
        db.collection('products').get(getOpts),
      ]);

      final brandsSnapshot = results[0] as QuerySnapshot;
      final catsSnapshot = results[1] as QuerySnapshot;
      final prodsSnapshot = results[2] as QuerySnapshot;

      // 1. Process Brands
      _brands = brandsSnapshot.docs.map((doc) => BrandModel(
         id: doc.id,
         name: doc['name'] ?? '',
         logo: doc['logo'] ?? '',
         productCount: doc['productCount'] ?? 0,
      )).toList();
      
      // 2. Process Categories
      _categories = catsSnapshot.docs.map((doc) => doc['name'] as String).toList();
      if (_categories.isNotEmpty && _selectedCategory == 'Sports') {
         _selectedCategory = _categories.first;
      }
      
      // 3. Process Products
      _allProducts = prodsSnapshot.docs.map((doc) => ProductModel.fromJson(doc.data() as Map<String, dynamic>, doc.id)).toList();
      
    } catch (e) {
      debugPrint("Error fetching store data: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<BrandModel> get brands => _brands;
  List<String> get categories => _categories;
  List<ProductModel> get allProducts => _allProducts;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;

  List<BrandModel> get filteredBrands => _searchQuery.isEmpty
      ? _brands
      : _brands
          .where(
              (b) => b.name.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();

  List<ProductModel> get selectedCategoryProducts => _allProducts
      .where((product) => product.category == _selectedCategory)
      .toList();

  void selectCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearch(String query) {
    _searchQuery = query;
    notifyListeners();
  }
}
