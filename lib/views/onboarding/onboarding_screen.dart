import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:lottie/lottie.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/widgets.dart';
import '../../core/router.dart';
import '../../viewmodels/viewmodels.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, String>> _pages = [
    {
      'asset': 'assets/animations/welcome.json',
      'title': 'Welcome to HazeCloset',
      'subtitle':
          'Your one-stop destination for effortless and enjoyable shopping',
    },
    {
      'asset': 'assets/animations/cart.json',
      'title': 'Shop Everything You Love!',
      'subtitle':
          'Discover top-quality products at the best prices with a seamless shopping experience',
    },
    {
      'asset': 'assets/animations/delivery.json',
      'title': 'Fast & Reliable Delivery!',
      'subtitle':
          'Get your favorite items delivered to your doorstep, anytime, anywhere',
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < 2) {
      _pageController.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.ease);
    } else {
      context.read<AuthViewModel>().completeOnboarding();
      context.go(AppRoutes.signIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: GestureDetector(
                  onTap: () {
                    context.read<AuthViewModel>().completeOnboarding();
                    context.go(AppRoutes.signIn);
                  },
                  child: Text('Skip',
                      style: AppTextStyles.body
                          .copyWith(color: AppColors.primary)),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) => _OnboardingPage(
                  data: _pages[i],
                  isActive: i == _currentPage,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SmoothPageIndicator(
                controller: _pageController,
                count: _pages.length,
                effect: ExpandingDotsEffect(
                  activeDotColor: AppColors.primary,
                  dotColor: AppColors.divider,
                  dotHeight: 8,
                  dotWidth: 20,
                  expansionFactor: 2,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AppButton(
                text: _currentPage == 2 ? 'Get Startted' : 'Next',
                onPressed: _next,
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatefulWidget {
  final Map<String, String> data;
  final bool isActive;
  const _OnboardingPage({
    required this.data,
    this.isActive = false,
  });

  @override
  State<_OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<_OnboardingPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final Widget animation = widget.data['asset']!.endsWith('.json')
        ? Lottie.asset(
            widget.data['asset']!,
            fit: BoxFit.contain,
            reverse: widget.data['asset']!.contains('delivery.json'),
            errorBuilder: (_, __, ___) => const Icon(Icons.shopping_bag,
                size: 180, color: AppColors.primary),
          )
        : Image.asset(
            widget.data['asset']!,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.shopping_bag,
                size: 180, color: AppColors.primary),
          );

    final Widget textBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(widget.data['title']!,
            style: AppTextStyles.heading2, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Text(widget.data['subtitle']!,
            style: AppTextStyles.bodyLight, textAlign: TextAlign.center),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool isWide = constraints.maxWidth >= 600;
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: textBlock),
                        const SizedBox(width: 24),
                        SizedBox(
                          width: 320,
                          height: 320,
                          child: animation,
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        SizedBox(
                          height: 280,
                          child: animation,
                        ),
                        const SizedBox(height: 24),
                        textBlock,
                      ],
                    ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}
