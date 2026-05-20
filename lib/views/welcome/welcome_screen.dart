import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/constants/country_data.dart';
import '../../core/widgets/widgets.dart';
import '../../core/router.dart';
import '../../viewmodels/currency_viewmodel.dart';
import '../../viewmodels/viewmodels.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _showCountrySelector(BuildContext context, CurrencyViewModel cVm) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (context, setState) {
            final filteredList = countryList.where((c) => 
               c['name']!.toLowerCase().contains(searchQuery.toLowerCase())).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Ship to & Currency', style: AppTextStyles.heading3),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: AppSearchBar(
                      hint: 'Search country',
                      onChanged: (val) {
                        setState(() {
                          searchQuery = val;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredList.length,
                      separatorBuilder: (_, __) => const Divider(color: AppColors.lightGrey),
                      itemBuilder: (context, index) {
                        final c = filteredList[index];
                        final isSelected = cVm.selectedCountry['code'] == c['code'];
                        return ListTile(
                          onTap: () {
                            cVm.setCountry(c);
                            Navigator.pop(context);
                          },
                          leading: Text(c['flag']!, style: const TextStyle(fontSize: 24)),
                          title: Text(c['name']!, style: AppTextStyles.body),
                          subtitle: Text('${c['currency']} (${c['symbol']})', style: AppTextStyles.small),
                          trailing: isSelected ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
                        );
                      },
                    ),
                  )
                ],
              ),
            );
          }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Consumer2<CurrencyViewModel, AuthViewModel>(
          builder: (context, cVm, authVm, child) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  Center(
                    child: Image.asset(
                      'assets/logo/APP_LOGO.png',
                      height: 200,
                      errorBuilder: (_,__,___) => const Icon(Icons.shopping_bag, size: 200, color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    'Welcome to HazeCloset',
                    style: AppTextStyles.heading1,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Please confirm your location to see pricing in your local currency.',
                    style: AppTextStyles.bodyLight,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  
                  Text('Your Location:', style: AppTextStyles.heading4),
                  const SizedBox(height: 8),
                  
                  GestureDetector(
                    onTap: () => _showCountrySelector(context, cVm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                      decoration: BoxDecoration(
                        color: AppColors.lightGrey,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Text(cVm.selectedCountry['flag'] ?? '', style: const TextStyle(fontSize: 32)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(cVm.selectedCountry['name'] ?? 'Select Country', style: AppTextStyles.heading3),
                                const SizedBox(height: 4),
                                Text(
                                  'Currency: ${cVm.selectedCountry['currency']} (${cVm.selectedCountry['symbol']})',
                                  style: AppTextStyles.small,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.grey),
                        ],
                      ),
                    ),
                  ),
                  
                  const Spacer(),
                  AppButton(
                    text: 'Continue',
                    onPressed: () {
                      cVm.confirmSelection();
                      if (authVm.hasSeenOnboarding) {
                         context.go(AppRoutes.signIn);
                      } else {
                         context.go(AppRoutes.onboarding);
                      }
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
