import 'package:go_router/go_router.dart';
import 'package:upstore/views/splash/splash_screen.dart';
import 'package:upstore/views/welcome/welcome_screen.dart';
import 'package:upstore/views/onboarding/onboarding_screen.dart';
import 'package:upstore/views/auth/sign_in_screen.dart';
import 'package:upstore/views/auth/create_account_screen.dart';
import 'package:upstore/views/auth/verify_email_screen.dart';
import 'package:upstore/views/auth/account_created_screen.dart';
import 'package:upstore/views/auth/forget_password_screen.dart';
import 'package:upstore/views/auth/email_sent_screen.dart';
import 'package:upstore/views/home/main_screen.dart';
import 'package:upstore/views/product/product_detail_screen.dart';
import 'package:upstore/views/product/product_view_screen.dart';
import 'package:upstore/views/product/product_list_screen.dart';
import 'package:upstore/views/cart/checkout_screen.dart';
import 'package:upstore/views/cart/cart_screen.dart';
import 'package:upstore/views/cart/order_review_screen.dart';
import 'package:upstore/views/cart/payment_success_screen.dart';
import 'package:upstore/views/profile/order_detail_screen.dart';
import 'package:upstore/views/store/store_screen.dart';
import 'package:upstore/views/store/brand_screen.dart';
import 'package:upstore/views/store/brand_products_screen.dart';
import 'package:upstore/views/store/sub_categories_screen.dart';
import 'package:upstore/views/store/view_all_products_screen.dart';
import 'package:upstore/views/profile/profile_screen.dart';
import 'package:upstore/views/profile/edit_profile_screen.dart';
import 'package:upstore/views/profile/change_name_screen.dart';
import 'package:upstore/views/profile/addresses_screen.dart';
import 'package:upstore/views/profile/add_address_screen.dart';
import 'package:upstore/views/profile/my_orders_screen.dart';
import 'package:upstore/models/product_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:upstore/viewmodels/viewmodels.dart';

class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String signIn = '/sign-in';
  static const String createAccount = '/create-account';
  static const String verifyEmail = '/verify-email';
  static const String accountCreated = '/account-created';
  static const String forgetPassword = '/forget-password';
  static const String emailSent = '/email-sent';
  static const String main = '/main';
  static const String productDetail = '/product-detail';
  static const String productView = '/product-view';
  static const String cart = '/cart';
  static const String orderReview = '/order-review';
  static const String paymentSuccess = '/payment-success';
  static const String brand = '/brand';
  static const String brandProducts = '/brand-products';
  static const String subCategories = '/sub-categories';
  static const String viewAllProducts = '/view-all-products';
  static const String editProfile = '/edit-profile';
  static const String changeName = '/change-name';
  static const String changeUsername = '/change-username';
  static const String changeEmail = '/change-email';
  static const String changePhone = '/change-phone';
  static const String changeGender = '/change-gender';
  static const String addresses = '/addresses';
  static const String addAddress = '/add-address';
  static const String editAddress = '/edit-address';
  static const String myOrders = '/my-orders';
  static const String welcome = '/welcome';
  static const String productList = '/product-list';
  static const String checkout = '/checkout';
  static const String orderDetail = '/order-detail';
}

final appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  redirect: (context, state) {
    // Safely check if we have a context that can access the provider
    try {
      final authVm = Provider.of<AuthViewModel>(context, listen: false);
      final user = FirebaseAuth.instance.currentUser;
      final isLoggedIn = authVm.isLoggedIn && user != null;
      final isEmailVerified = user?.emailVerified ?? false;
      
      final path = state.matchedLocation;
      final isAuthRoute = path == AppRoutes.welcome ||
                          path == AppRoutes.onboarding ||
                          path == AppRoutes.signIn ||
                          path == AppRoutes.createAccount ||
                          path == AppRoutes.forgetPassword ||
                          path == AppRoutes.emailSent;
                          
      if (isLoggedIn && isAuthRoute) {
         if (isEmailVerified) {
           return AppRoutes.main;
         } else {
           return AppRoutes.verifyEmail;
         }
      }
    } catch (e) {
      // Provider might not be available yet during early initialization
    }
    return null;
  },
  routes: [
    GoRoute(path: AppRoutes.splash, builder: (c, s) => const SplashScreen()),
    GoRoute(path: AppRoutes.welcome, builder: (c, s) => const WelcomeScreen()),
    GoRoute(
        path: AppRoutes.onboarding,
        builder: (c, s) => const OnboardingScreen()),
    GoRoute(path: AppRoutes.signIn, builder: (c, s) => const SignInScreen()),
    GoRoute(
        path: AppRoutes.createAccount,
        builder: (c, s) => const CreateAccountScreen()),
    GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (c, s) => const VerifyEmailScreen()),
    GoRoute(
        path: AppRoutes.accountCreated,
        builder: (c, s) => const AccountCreatedScreen()),
    GoRoute(
        path: AppRoutes.forgetPassword,
        builder: (c, s) => const ForgetPasswordScreen()),
    GoRoute(
      path: AppRoutes.emailSent,
      builder: (c, s) {
        final email = s.extra as String? ?? '';
        return EmailSentScreen(email: email);
      },
    ),
    GoRoute(path: AppRoutes.main, builder: (c, s) => const MainScreen()),
    GoRoute(
      path: AppRoutes.productDetail,
      builder: (c, s) {
        final product = s.extra as ProductModel;
        return ProductDetailScreen(product: product);
      },
    ),
    GoRoute(
      path: AppRoutes.productView,
      builder: (c, s) {
        final imageUrl = s.extra as String? ?? '';
        return ProductViewScreen(imageUrl: imageUrl);
      },
    ),
    GoRoute(path: AppRoutes.cart, builder: (c, s) => const CartScreen()),
    GoRoute(
        path: AppRoutes.orderReview,
        builder: (c, s) => const OrderReviewScreen()),
    GoRoute(
        path: AppRoutes.checkout,
        builder: (c, s) {
          // extra is non-null only when coming from the Buy-Now flow
          // (product_detail_screen.dart passes a List<CartItemModel>).
          // For the regular cart-flow it is null, which keeps cart behaviour.
          final buyNow = s.extra as List<CartItemModel>?;
          return CheckoutScreen(buyNowItems: buyNow);
        }),
    GoRoute(
        path: AppRoutes.paymentSuccess,
        builder: (c, s) => const PaymentSuccessScreen()),
    GoRoute(
      path: AppRoutes.productList,
      builder: (c, s) {
        final category = s.extra as String?;
        return ProductListScreen(initialCategory: category);
      },
    ),
    GoRoute(path: AppRoutes.brand, builder: (c, s) => const BrandScreen()),
    GoRoute(
      path: AppRoutes.brandProducts,
      builder: (c, s) {
        final brandName = s.extra as String? ?? '';
        return BrandProductsScreen(brandName: brandName);
      },
    ),
    GoRoute(
      path: AppRoutes.subCategories,
      builder: (c, s) {
        final category = s.extra as String? ?? '';
        return SubCategoriesScreen(category: category);
      },
    ),
    GoRoute(
      path: AppRoutes.viewAllProducts,
      builder: (c, s) {
        final title = s.extra as String? ?? '';
        return ViewAllProductsScreen(title: title);
      },
    ),
    GoRoute(
        path: AppRoutes.editProfile,
        builder: (c, s) => const EditProfileScreen()),
    GoRoute(
        path: AppRoutes.changeName,
        builder: (c, s) => const ChangeNameScreen()),
    GoRoute(
        path: AppRoutes.changeUsername,
        builder: (c, s) => const ChangeUsernameScreen()),
    GoRoute(
        path: AppRoutes.changeEmail,
        builder: (c, s) => const ChangeEmailScreen()),
    GoRoute(
        path: AppRoutes.changePhone,
        builder: (c, s) => const ChangePhoneScreen()),
    GoRoute(
        path: AppRoutes.changeGender,
        builder: (c, s) => const ChangeGenderScreen()),
    GoRoute(
        path: AppRoutes.addresses, builder: (c, s) => const AddressesScreen()),
    GoRoute(
        path: AppRoutes.addAddress,
        builder: (c, s) => const AddAddressScreen()),
    GoRoute(
      path: AppRoutes.editAddress,
      builder: (c, s) {
        final address = s.extra as AddressModel;
        return AddAddressScreen(address: address);
      },
    ),
    GoRoute(
        path: AppRoutes.myOrders, builder: (c, s) => const MyOrdersScreen()),
    GoRoute(
        path: AppRoutes.orderDetail,
        builder: (c, s) {
          final order = s.extra as OrderModel;
          return OrderDetailScreen(order: order);
        }),
  ],
);
