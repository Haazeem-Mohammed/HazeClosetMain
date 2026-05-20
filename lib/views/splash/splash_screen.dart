import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/app_colors.dart';
import '../../core/router.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/viewmodels.dart';
import '../../viewmodels/currency_viewmodel.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        // Automatically fetch authentication status locally!
        final authVm = Provider.of<AuthViewModel>(context, listen: false);
        final cVm = Provider.of<CurrencyViewModel>(context, listen: false);
        final user = FirebaseAuth.instance.currentUser;
        
        if (authVm.isLoggedIn && user != null) {
          if (!user.emailVerified) {
             context.go(AppRoutes.verifyEmail);
          } else {
             context.go(AppRoutes.main);
          }
        } else if (!cVm.hasSelectedCountry) {
          context.go(AppRoutes.welcome);
        } else if (authVm.hasSeenOnboarding) {
          context.go(AppRoutes.signIn);
        } else {
          context.go(AppRoutes.onboarding);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        children: [
          Center(
            child: Image.asset(
              'assets/logo/APP_LOGO.png',
              width: 200,
              height: 200,
              errorBuilder: (_, __, ___) => const Text('UP',
                  style: TextStyle(
                    fontSize: 60,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black,
                  )),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'from',
                    style: TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Image.asset(
                    'assets/logo/from.png',
                    height: 50,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
