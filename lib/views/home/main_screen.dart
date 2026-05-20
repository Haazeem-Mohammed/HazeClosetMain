import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/widgets.dart';
import '../home/home_screen.dart';
import '../store/store_screen.dart';
import '../wishlist/wishlist_screen.dart';
import 'package:flutter/services.dart';
import '../profile/profile_screen.dart';
import '../../viewmodels/viewmodels.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();

  @override
  Widget build(BuildContext context) {
    return Consumer<NavigationViewModel>(
      builder: (_, navVm, __) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          if (navVm.currentIndex != 0) {
            navVm.setCurrentIndex(0);
          } else {
            final shouldClose = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                title: const Text('Exit Application'),
                content: const Text('Are you sure you want to close this application?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('No', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Yes', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
            if (shouldClose == true) {
              SystemNavigator.pop();
            }
          }
        },
        child: Scaffold(
          body: IndexedStack(
            index: navVm.currentIndex,
            children: [
              HomeScreen(key: _homeKey),
              const StoreScreen(),
              const WishlistScreen(),
              const ProfileScreen(),
            ],
          ),
          bottomNavigationBar: AppBottomNav(
            currentIndex: navVm.currentIndex,
            onTap: (index) {
              if (index == 0 && navVm.currentIndex == 0) {
                _homeKey.currentState?.scrollToTop();
              } else {
                navVm.setCurrentIndex(index);
              }
            },
          ),
        ),
      ),
    );
  }
}
