import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_links/app_links.dart';
import 'core/router.dart';
import 'viewmodels/viewmodels.dart';
import 'viewmodels/currency_viewmodel.dart';
import 'viewmodels/connectivity_viewmodel.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/services/firebase_setup_service.dart';
import 'core/services/connectivity_service.dart';
import 'core/services/product_service.dart';
import 'core/widgets/app_lock_wrapper.dart';
import 'core/widgets/connectivity_wrapper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Create collections and upload data if Firestore is currently empty
  await FirebaseSetupService.uploadDummyDataIfEmpty();

  // ── Initialise connectivity monitoring before the first frame ─────────────
  await ConnectivityService.instance.initialize();

  final prefs = await SharedPreferences.getInstance();
  runApp(UPStoreApp(prefs: prefs));
}

class UPStoreApp extends StatefulWidget {
  final SharedPreferences prefs;
  const UPStoreApp({super.key, required this.prefs});

  @override
  State<UPStoreApp> createState() => _UPStoreAppState();
}

class _UPStoreAppState extends State<UPStoreApp> {
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  // ── Deep Link Initialisation ───────────────────────────────────────────────
  Future<void> _initDeepLinks() async {
    _appLinks = AppLinks();

    // ① Cold-start / terminated-state link
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        // Delay so the router is fully mounted before we navigate
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleDeepLink(initialUri);
        });
      }
    } catch (e) {
      debugPrint('DeepLink: getInitialLink error – $e');
    }

    // ② Foreground / resumed-state links
    _linkSub = _appLinks.uriLinkStream.listen(
      _handleDeepLink,
      onError: (e) => debugPrint('DeepLink: stream error – $e'),
    );
  }

  /// Parses [uri] and navigates to [ProductDetailScreen] for links matching:
  ///   hazecloset://product?id={productId}
  ///   or https://hazecloset.app/product?id={productId}
  Future<void> _handleDeepLink(Uri uri) async {
    debugPrint('DeepLink received: $uri');

    String? productId;

    // Check for custom scheme
    if (uri.scheme == 'hazecloset' && uri.host == 'product') {
      productId = uri.queryParameters['id'];
    } 
    // Check for HTTP/HTTPS web links
    else if ((uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host == 'hazecloset-a1406.web.app' &&
        uri.path == '/product') {
      productId = uri.queryParameters['id'];
    }

    if (productId == null || productId.isEmpty) {
      debugPrint('DeepLink: missing product id or unrecognized scheme');
      return;
    }

    try {
      final product = await ProductService.fetchById(productId);
      if (product == null) {
        debugPrint('DeepLink: product $productId not found in Firestore');
        return;
      }

      // Navigate using the GoRouter instance directly (works from any context)
      appRouter.push(AppRoutes.productDetail, extra: product);
    } catch (e) {
      debugPrint('DeepLink: failed to fetch product – $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ── Connectivity must come first so all other providers can see it ──
        ChangeNotifierProvider(create: (_) => ConnectivityViewModel()),

        ChangeNotifierProvider(create: (_) => CurrencyViewModel(widget.prefs)),
        ChangeNotifierProvider(create: (_) => AuthViewModel(widget.prefs)),
        ChangeNotifierProvider(create: (_) => HomeViewModel()),
        ChangeNotifierProvider(create: (_) => CartViewModel(widget.prefs)),
        ChangeNotifierProvider(create: (_) => WishlistViewModel(widget.prefs)),
        ChangeNotifierProvider(create: (_) => ProductViewModel()),
        ChangeNotifierProvider(create: (_) => ProfileViewModel(widget.prefs)),
        ChangeNotifierProvider(create: (_) => StoreViewModel()),
        ChangeNotifierProvider(create: (_) => NavigationViewModel()),
      ],
      child: MaterialApp.router(
        title: 'HazeCloset',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0857A0)),
          fontFamily: 'Poppins',
          scaffoldBackgroundColor: const Color(0xFFFFFFFF),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFFFFFFF),
            foregroundColor: Color(0xFF1A1A1A),
            elevation: 0,
          ),
        ),
        routerConfig: appRouter,
        builder: (context, child) {
          // Layer order (bottom → top):
          //   1. Router child (pages / nav shell)
          //   2. AppLockWrapper (biometric overlay)
          //   3. ConnectivityWrapper (offline overlay – topmost)
          return ConnectivityWrapper(
            child: AppLockWrapper(child: child!),
          );
        },
      ),
    );
  }
}
