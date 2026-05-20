import 'dart:io';
import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/widgets.dart';
import '../../core/router.dart';
import '../../viewmodels/viewmodels.dart';
import '../../viewmodels/currency_viewmodel.dart';
import '../../models/product_model.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/order_service.dart';
import 'package:firebase_core/firebase_core.dart';


// ─── Profile Screen ───────────────────────────────────────────────

// Returns a user-friendly message for Firebase Storage exceptions.
String _storageErrorMessage(Object e) {
  if (e is FirebaseException) {
    switch (e.code) {
      case 'storage/unauthorized':
        return 'Permission denied. Check Firebase Storage security rules.';
      case 'storage/canceled':
        return 'Upload was cancelled.';
      case 'storage/quota-exceeded':
        return 'Storage quota exceeded. Contact support.';
      case 'storage/invalid-checksum':
        return 'Upload corrupted. Please try again.';
      default:
        return 'Upload failed [${e.code}]: ${e.message}';
    }
  }
  return 'Upload failed. Check your internet connection.';
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfileViewModel>(
      builder: (_, vm, __) => Scaffold(
        backgroundColor: AppColors.white,
        body: SingleChildScrollView(
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  ClipPath(
                    clipper: _HeaderClipper(),
                    child: Container(
                      height: 160,
                      width: double.infinity,
                      color: AppColors.primary,
                      child: SafeArea(bottom: false, child: const SizedBox()),
                    ),
                  ),
                  Positioned(
                    top: 70,
                    child: GestureDetector(
                      onTap: () => _showProfileImageViewer(context, vm.profileImagePath),
                      child: Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.white,
                          border: Border.all(color: AppColors.primary, width: 3),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: ClipOval(
                            child: _ProfileAvatar(
                              imagePath: vm.profileImagePath,
                              size: 110,
                              iconSize: 60,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(vm.fullName, style: AppTextStyles.heading3),
                            Text(vm.email, style: AppTextStyles.bodyLight),
                          ],
                        ),
                        IconButton(
                          onPressed: () => context.push(AppRoutes.editProfile),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text('Account Settings', style: AppTextStyles.heading3),
                    const SizedBox(height: 16),
                    _MenuItem(
                      icon: Icons.home_outlined,
                      title: 'My Addresses',
                      subtitle: 'Set shopping delivery addresses',
                      onTap: () => context.push(AppRoutes.addresses),
                    ),
                    const SizedBox(height: 16),
                    _MenuItem(
                      icon: Icons.shopping_cart_outlined,
                      title: 'My Cart',
                      subtitle: 'Add, remove products and move to checkout',
                      onTap: () => context.push(AppRoutes.cart),
                    ),
                    const SizedBox(height: 16),
                    _MenuItem(
                      icon: Icons.inbox_outlined,
                      title: 'My Orders',
                      subtitle: 'In-progress and Completed Orders',
                      onTap: () => context.push(AppRoutes.myOrders),
                    ),
                    const SizedBox(height: 24),
                    Text('Security', style: AppTextStyles.heading3),
                    const SizedBox(height: 16),
                    const _BiometricSwitchTile(),
                    const SizedBox(height: 32),
                    AppButton(
                      text: 'Logout',
                      isOutlined: true,
                      onPressed: () async {
                         await context.read<AuthViewModel>().logOut();
                         if (context.mounted) {
                           context.read<ProfileViewModel>().clearProfile();
                           context.read<WishlistViewModel>().clearWishlist();
                           context.read<CartViewModel>().clearCart();
                           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Logged out successfully!', style: TextStyle(color: Colors.white)), backgroundColor: Colors.green));
                           context.go(AppRoutes.signIn);
                         }
                      },
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const _MenuItem(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style:
                      AppTextStyles.body.copyWith(fontWeight: FontWeight.bold)),
              Text(subtitle, style: AppTextStyles.small),
            ],
          )),
        ],
      ),
    );
  }
}

// ─── Edit Profile Screen ──────────────────────────────────────────
class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfileViewModel>(
      builder: (_, vm, __) => Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.black),
              onPressed: () => context.pop()),
          title: Text('Edit Profile', style: AppTextStyles.heading3),
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 16),
              Center(
                child: GestureDetector(
                  onTap: () async {
                    final picker = ImagePicker();
                    final pickedFile = await picker.pickImage(
                        source: ImageSource.gallery,
                        imageQuality: 100);
                    if (pickedFile != null && context.mounted) {
                      try {
                        await context
                            .read<ProfileViewModel>()
                            .updateProfileImage(pickedFile);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  _storageErrorMessage(e)),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      }
                    }
                  },
                  child: Stack(
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary, width: 2),
                        ),
                        child: Stack(
                          children: [
                            ClipOval(
                              child: _ProfileAvatar(
                                imagePath: vm.profileImagePath,
                                size: 90,
                                iconSize: 50,
                              ),
                            ),
                            if (vm.isUploadingImage)
                              Container(
                                color: Colors.black.withValues(alpha: 0.4),
                                child: const Center(
                                  child: ModernCenterLoader(),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                              color: AppColors.primary, shape: BoxShape.circle),
                          child: const Icon(Icons.edit,
                              color: AppColors.white, size: 14),
                        ),
                      ),
                    ],
                  ),
              ),
              ),

              const Divider(height: 32),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Account Settings', style: AppTextStyles.heading3),
                    const SizedBox(height: 12),
                    _SettingRow(
                        label: 'Name',
                        value: vm.fullName,
                        onTap: () => context.push(AppRoutes.changeName)),
                    _SettingRow(
                        label: 'Username',
                        value: vm.username,
                        onTap: () => context.push(AppRoutes.changeUsername)),
                    const Divider(height: 24),
                    Text('Profile Settings', style: AppTextStyles.heading3),
                    const SizedBox(height: 12),
                    _SettingRow(
                      label: 'User ID',
                      value: vm.userId,
                      trailing: IconButton(
                        icon: const Icon(Icons.copy_outlined, size: 18),
                        onPressed: () =>
                            Clipboard.setData(ClipboardData(text: vm.userId)),
                      ),
                    ),
                    _SettingRow(
                        label: 'Email',
                        value: vm.email,
                        onTap: () => context.push(AppRoutes.changeEmail)),
                    _SettingRow(
                        label: 'Phone Number',
                        value: vm.phone,
                        onTap: () => context.push(AppRoutes.changePhone)),
                    _SettingRow(
                        label: 'Gender',
                        value: vm.gender,
                        onTap: () => context.push(AppRoutes.changeGender)),
                    const SizedBox(height: 24),
                    Center(
                      child: TextButton(
                        onPressed: () {
                           showDialog(
                             context: context,
                             builder: (dialogCtx) => AlertDialog(
                               title: const Text('Close Account?', style: TextStyle(fontWeight: FontWeight.bold)),
                               content: const Text(
                                 'Are you absolutely sure? This will permanently delete your profile, addresses, and order history from our servers. This action cannot be undone.',
                                 style: TextStyle(fontSize: 14),
                               ),
                               actions: [
                                 TextButton(
                                   onPressed: () => Navigator.pop(dialogCtx),
                                   child: const Text('Cancel', style: TextStyle(color: AppColors.grey)),
                                 ),
                                 TextButton(
                                   onPressed: () async {
                                      Navigator.pop(context); // Close dialog
                                      try {
                                        final authVm = context.read<AuthViewModel>();
                                        await authVm.deleteAccount();
                                        if (context.mounted) {
                                          context.read<ProfileViewModel>().clearProfile();
                                          context.read<WishlistViewModel>().clearWishlist();
                                          context.read<CartViewModel>().clearCart();
                                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account permanently closed. We are sorry to see you go!'), backgroundColor: Colors.orange));
                                          context.go(AppRoutes.onboarding);
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'), backgroundColor: Colors.red));
                                        }
                                      }
                                   },
                                   child: const Text('Close Account', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                                 ),
                               ],
                             ),
                           );
                        },
                        child: Text('Close Account',
                            style: AppTextStyles.body
                                .copyWith(color: Colors.orange)),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  final String label, value;
  final VoidCallback? onTap;
  final Widget? trailing;
  const _SettingRow(
      {required this.label, required this.value, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTextStyles.bodyLight),
            Row(children: [
              Text(value, style: AppTextStyles.body),
              const SizedBox(width: 8),
              trailing ??
                  (onTap != null
                      ? const Icon(Icons.arrow_forward_ios,
                          size: 14, color: AppColors.grey)
                      : const SizedBox()),
            ]),
          ],
        ),
      ),
    );
  }
}

// ─── Change Name Screen ───────────────────────────────────────────
class ChangeNameScreen extends StatefulWidget {
  const ChangeNameScreen({super.key});
  @override
  State<ChangeNameScreen> createState() => _ChangeNameScreenState();
}

class _ChangeNameScreenState extends State<ChangeNameScreen> {
  final _firstCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final vm = context.read<ProfileViewModel>();
    _firstCtrl.text = vm.firstName;
    _lastCtrl.text = vm.lastName;
  }

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => context.pop()),
        title: Text('Change Name', style: AppTextStyles.heading3),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Update your name to keep your profile accurate and personalized',
                style: AppTextStyles.bodyLight),
            const SizedBox(height: 32),
            AppTextField(
                hint: 'First Name',
                prefixIcon: Icons.person_outline,
                controller: _firstCtrl),
            const SizedBox(height: 16),
            AppTextField(
                hint: 'Last Name',
                prefixIcon: Icons.person_outline,
                controller: _lastCtrl),
            const SizedBox(height: 24),
            AppButton(
                text: 'Save',
                onPressed: () {
                  context
                      .read<ProfileViewModel>()
                      .updateName(_firstCtrl.text, _lastCtrl.text);
                  context.pop();
                }),
          ],
        ),
      ),
    );
  }
}

// ─── Change Username Screen ──────────────────────────────────────
class ChangeUsernameScreen extends StatefulWidget {
  const ChangeUsernameScreen({super.key});
  @override
  State<ChangeUsernameScreen> createState() => _ChangeUsernameScreenState();
}

class _ChangeUsernameScreenState extends State<ChangeUsernameScreen> {
  final _usernameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final vm = context.read<ProfileViewModel>();
    _usernameCtrl.text = vm.username;
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => context.pop()),
        title: Text('Change Username', style: AppTextStyles.heading3),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Update your username to a unique and memorable one',
                style: AppTextStyles.bodyLight),
            const SizedBox(height: 32),
            AppTextField(
                hint: 'Username',
                prefixIcon: Icons.person_outline,
                controller: _usernameCtrl),
            const SizedBox(height: 24),
            AppButton(
                text: 'Save',
                onPressed: () async {
                  if (_usernameCtrl.text.trim().isEmpty) return;
                  
                  final success = await context
                      .read<ProfileViewModel>()
                      .updateUsername(_usernameCtrl.text.trim());
                      
                  if (context.mounted) {
                    if (success) {
                      context.pop();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Username already taken. Please try another.')),
                      );
                    }
                  }
                }),
          ],
        ),
      ),
    );
  }
}

// ─── Change Email Screen ──────────────────────────────────────────
class ChangeEmailScreen extends StatefulWidget {
  const ChangeEmailScreen({super.key});
  @override
  State<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<ChangeEmailScreen> {
  final _emailCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final vm = context.read<ProfileViewModel>();
    _emailCtrl.text = vm.email;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => context.pop()),
        title: Text('Change Email', style: AppTextStyles.heading3),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Update your email address to keep your account secure',
                style: AppTextStyles.bodyLight),
            const SizedBox(height: 32),
            AppTextField(
                hint: 'Email Address',
                prefixIcon: Icons.email_outlined,
                controller: _emailCtrl),
            const SizedBox(height: 24),
            AppButton(
                text: 'Save',
                onPressed: () {
                  context.read<ProfileViewModel>().updateEmail(_emailCtrl.text);
                  context.pop();
                }),
          ],
        ),
      ),
    );
  }
}

// ─── Change Phone Screen ──────────────────────────────────────────
class ChangePhoneScreen extends StatefulWidget {
  const ChangePhoneScreen({super.key});
  @override
  State<ChangePhoneScreen> createState() => _ChangePhoneScreenState();
}

class _ChangePhoneScreenState extends State<ChangePhoneScreen> {
  final _phoneCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final vm = context.read<ProfileViewModel>();
    _phoneCtrl.text = vm.phone;
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => context.pop()),
        title: Text('Change Phone Number', style: AppTextStyles.heading3),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Update your phone number for better contact and delivery',
                style: AppTextStyles.bodyLight),
            const SizedBox(height: 32),
            AppTextField(
                hint: 'Phone Number',
                prefixIcon: Icons.phone_outlined,
                controller: _phoneCtrl),
            const SizedBox(height: 24),
            AppButton(
                text: 'Save',
                onPressed: () {
                  context.read<ProfileViewModel>().updatePhone(_phoneCtrl.text);
                  context.pop();
                }),
          ],
        ),
      ),
    );
  }
}

// ─── Change Gender Screen ────────────────────────────────────────
class ChangeGenderScreen extends StatefulWidget {
  const ChangeGenderScreen({super.key});
  @override
  State<ChangeGenderScreen> createState() => _ChangeGenderScreenState();
}

class _ChangeGenderScreenState extends State<ChangeGenderScreen> {
  late String _selectedGender;

  @override
  void initState() {
    super.initState();
    final vm = context.read<ProfileViewModel>();
    _selectedGender = vm.gender;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => context.pop()),
        title: Text('Change Gender', style: AppTextStyles.heading3),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select your gender to personalize your experience',
                style: AppTextStyles.bodyLight),
            const SizedBox(height: 32),
            ..._buildGenderOptions(),
            const SizedBox(height: 24),
            AppButton(
                text: 'Save',
                onPressed: () {
                  context
                      .read<ProfileViewModel>()
                      .updateGender(_selectedGender);
                  context.pop();
                }),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildGenderOptions() {
    final genders = ['Male', 'Female', 'Other'];
    return genders
        .map(
          (gender) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedGender = gender;
                });
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _selectedGender == gender
                      ? AppColors.primary.withValues(alpha: 0.1)
                      : AppColors.white,
                  border: Border.all(
                    color: _selectedGender == gender
                        ? AppColors.primary
                        : AppColors.divider,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _selectedGender == gender
                              ? AppColors.primary
                              : AppColors.divider,
                          width: 2,
                        ),
                      ),
                      child: _selectedGender == gender
                          ? Center(
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Text(gender, style: AppTextStyles.body),
                  ],
                ),
              ),
            ),
          ),
        )
        .toList();
  }
}

// ─── Addresses Screen ─────────────────────────────────────────────
class AddressesScreen extends StatelessWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ProfileViewModel>(
      builder: (_, vm, __) => Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.black),
              onPressed: () => context.pop()),
          title: Text('Addresses', style: AppTextStyles.heading3),
        ),
        body: Stack(
          children: [
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: vm.addresses.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => vm.selectAddress(i),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: vm.addresses[i].isSelected
                        ? AppColors.selectedAddress
                        : AppColors.white,
                    border: Border.all(
                      color: vm.addresses[i].isSelected
                          ? AppColors.primary
                          : AppColors.divider,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                          child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(vm.addresses[i].name,
                              style: AppTextStyles.body.copyWith(
                                fontWeight: FontWeight.bold,
                                color: vm.addresses[i].isSelected
                                    ? AppColors.white
                                    : AppColors.textDark,
                              )),
                          Text(vm.addresses[i].phone,
                              style: AppTextStyles.small.copyWith(
                                  color: vm.addresses[i].isSelected
                                      ? AppColors.white
                                      : AppColors.textLight)),
                          Text(vm.addresses[i].fullAddress,
                              style: AppTextStyles.small.copyWith(
                                  color: vm.addresses[i].isSelected
                                      ? AppColors.white
                                      : AppColors.textLight)),
                        ],
                      )),
                      if (vm.addresses[i].isSelected)
                        Container(
                          width: 28,
                          height: 28,
                          decoration: const BoxDecoration(
                              color: AppColors.primary, shape: BoxShape.circle),
                          child: const Icon(Icons.check,
                              color: AppColors.white, size: 16),
                        ),
                      const SizedBox(width: 12),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () => context.push(AppRoutes.editAddress,
                                extra: vm.addresses[i]),
                            child: Icon(Icons.edit_outlined,
                                color: vm.addresses[i].isSelected
                                    ? AppColors.white
                                    : AppColors.primary,
                                size: 20),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () => vm.removeAddress(vm.addresses[i].id),
                            child: Icon(Icons.delete_outline,
                                color: vm.addresses[i].isSelected
                                    ? AppColors.white
                                    : Colors.red,
                                size: 20),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 24,
              right: 24,
              child: GestureDetector(
                onTap: () => context.push(AppRoutes.addAddress),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(14)),
                  child:
                      const Icon(Icons.add, color: AppColors.white, size: 28),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Add New Address Screen ───────────────────────────────────────
class AddAddressScreen extends StatefulWidget {
  final AddressModel? address;
  const AddAddressScreen({super.key, this.address});
  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();
  final _postalCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.address != null) {
      _nameCtrl.text = widget.address!.name;
      _phoneCtrl.text = widget.address!.phone;
      _streetCtrl.text = widget.address!.street;
      _postalCtrl.text = widget.address!.postalCode;
      _cityCtrl.text = widget.address!.city;
      _stateCtrl.text = widget.address!.state;
      _countryCtrl.text = widget.address!.country;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _streetCtrl.dispose();
    _postalCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _countryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => context.pop()),
        title: Text(widget.address == null ? 'Add new Address' : 'Edit Address',
            style: AppTextStyles.heading3),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            AppTextField(
                hint: 'Name',
                prefixIcon: Icons.person_outline,
                controller: _nameCtrl),
            const SizedBox(height: 16),
            AppTextField(
                hint: 'Phone Number',
                prefixIcon: Icons.phone_android_outlined,
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                  child: AppTextField(
                      hint: 'Street',
                      prefixIcon: Icons.add_road,
                      controller: _streetCtrl)),
              const SizedBox(width: 12),
              Expanded(
                  child: AppTextField(
                      hint: 'Postal Code',
                      prefixIcon: Icons.terminal_outlined,
                      controller: _postalCtrl,
                      keyboardType: TextInputType.number)),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                  child: AppTextField(
                      hint: 'City',
                      prefixIcon: Icons.location_city_outlined,
                      controller: _cityCtrl)),
              const SizedBox(width: 12),
              Expanded(
                  child: AppTextField(
                      hint: 'State',
                      prefixIcon: Icons.analytics_outlined,
                      controller: _stateCtrl)),
            ]),
            const SizedBox(height: 16),
            AppTextField(
                hint: 'Country',
                prefixIcon: Icons.language,
                controller: _countryCtrl),
            const SizedBox(height: 32),
            AppButton(
                text: 'Save',
                onPressed: () {
                  if (_nameCtrl.text.trim().isEmpty ||
                      _phoneCtrl.text.trim().isEmpty ||
                      _streetCtrl.text.trim().isEmpty ||
                      _cityCtrl.text.trim().isEmpty ||
                      _stateCtrl.text.trim().isEmpty ||
                      _postalCtrl.text.trim().isEmpty ||
                      _countryCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please fill in all fields, they are required.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        backgroundColor: Colors.red,
                        duration: Duration(seconds: 2),
                      ),
                    );
                    return;
                  }

                  final newAddress = AddressModel(
                    id: widget.address?.id ?? DateTime.now().toString(),
                    name: _nameCtrl.text.trim(),
                    phone: _phoneCtrl.text.trim(),
                    street: _streetCtrl.text.trim(),
                    city: _cityCtrl.text.trim(),
                    state: _stateCtrl.text.trim(),
                    postalCode: _postalCtrl.text.trim(),
                    country: _countryCtrl.text.trim(),
                    isSelected: widget.address?.isSelected ?? false,
                  );

                  if (widget.address != null) {
                    context.read<ProfileViewModel>().updateAddress(newAddress);
                  } else {
                    context.read<ProfileViewModel>().addAddress(newAddress);
                  }
                  context.pop();
                }),
          ],
        ),
      ),
    );
  }
}

// ─── My Orders Screen ─────────────────────────────────────────────
class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<CurrencyViewModel>(
      builder: (_, cVm, __) => Scaffold(
        backgroundColor: AppColors.white,
        appBar: AppBar(
          backgroundColor: AppColors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.black),
            onPressed: () => context.pop(),
          ),
          title: Text('My Orders', style: AppTextStyles.heading3),
        ),
        body: StreamBuilder<List<Map<String, dynamic>>>(
          stream: OrderService.watchUserOrders(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const ModernCenterLoader();
            }
            if (snapshot.hasError) {
              return Center(child: Text('Error loading orders: ${snapshot.error}'));
            }
            final maps = snapshot.data ?? [];
            if (maps.isEmpty) {
              return Center(
                child: Text(
                  'No real orders yet.\nPlace an order in checkout to see it here!',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyLight,
                ),
              );
            }
            final orders = maps.map((m) => OrderModel.fromJson(m)).toList();

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final order = orders[i];
                return GestureDetector(
                  onTap: () => context.push(AppRoutes.orderDetail, extra: order),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.directions_boat_outlined, color: AppColors.primary),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      order.status,
                                      style: AppTextStyles.body.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      '${order.orderDate.day} ${_monthName(order.orderDate.month)} ${order.orderDate.year}',
                                      style: AppTextStyles.small,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.grey),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (order.firstProductImage.isNotEmpty)
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: AppColors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: CachedNetworkImage(
                                    imageUrl: order.firstProductImage.isNotEmpty ? order.firstProductImage : 'https://via.placeholder.com/150',
                                    fit: BoxFit.contain,
                                    placeholder: (_, __) => Container(color: AppColors.lightGrey),
                                    errorWidget: (_, __, ___) => const Icon(Icons.image, color: AppColors.grey),
                                  ),
                                ),
                              ),
                            if (order.firstProductImage.isNotEmpty) const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.firstProductName,
                                    style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${order.totalItems} item(s) • ${cVm.formatPrice(order.total)}',
                                    style: AppTextStyles.small,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(color: AppColors.white),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(Icons.label_outline, color: AppColors.grey, size: 18),
                                  const SizedBox(width: 6),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Order', style: AppTextStyles.small),
                                      Text(
                                        order.orderId,
                                        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today_outlined, color: AppColors.grey, size: 18),
                                  const SizedBox(width: 6),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Order', style: AppTextStyles.small),
                                      Text(
                                        '${order.deliveryDate.day} ${_monthName(order.deliveryDate.month)} ${order.deliveryDate.year}',
                                        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }
}

class _HeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 40);
    path.quadraticBezierTo(
        size.width / 2, size.height, size.width, size.height - 40);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _BiometricSwitchTile extends StatefulWidget {
  const _BiometricSwitchTile();

  @override
  State<_BiometricSwitchTile> createState() => _BiometricSwitchTileState();
}

class _BiometricSwitchTileState extends State<_BiometricSwitchTile> {
  final BiometricService _bioService = BiometricService();
  bool _isLocked = false;
  bool _isSupported = false;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    if (kIsWeb) return;
    
    _isSupported = await _bioService.hasBiometrics();
    _isLocked = await _bioService.isAppLockEnabled();
    if (context.mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return const SizedBox(); // Not supported on web
    
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.fingerprint, color: AppColors.primary),
      ),
      title: Text('App Lock', style: AppTextStyles.body),
      subtitle: Text('Require Face ID / Fingerprint to open app', style: AppTextStyles.bodyLight.copyWith(fontSize: 12)),
      trailing: Switch(
        value: _isLocked,
        activeThumbColor: AppColors.primary,
        onChanged: _isSupported 
          ? (val) async {
              // Verify identity before toggling lock
              bool authenticated = await _bioService.authenticate();
              if (authenticated) {
                await _bioService.setAppLockEnabled(val);
                setState(() => _isLocked = val);
              }
            }
          : null, // Disabled if device has no security
      ),
    );
  }
}


// ─── Profile Image Viewer ────────────────────────────────────────────────────
void _showProfileImageViewer(BuildContext context, String? imagePath) {
  showDialog(
    context: context,
    barrierColor: Colors.black87,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // ── Image ──────────────────────────────────────────────────────────
          Hero(
            tag: 'profile_avatar',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _ProfileAvatar(
                imagePath: imagePath,
                size: double.infinity,
                iconSize: 80,
              ),
            ),
          ),
          // ── Close button ──────────────────────────────────────────────────
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 20, color: Colors.black87),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

// ─── Profile Avatar Helper ────────────────────────────────────────────────
/// Single source-of-truth for rendering a profile picture.
/// Handles all image-source variants cleanly:
///   • https://… → CachedNetworkImage (mobile) / Image.network (web)
///   • data:image… (legacy base64) → Image.memory  [backward-compat]
///   • /local/path → Image.file  [guest / unauthenticated]
///   • null / empty → default asset placeholder
class _ProfileAvatar extends StatelessWidget {
  final String? imagePath;
  final double size;
  final double iconSize;

  const _ProfileAvatar({
    required this.imagePath,
    required this.size,
    required this.iconSize,
  });

  @override
  Widget build(BuildContext context) {
    final path = imagePath;

    // ── Default placeholder ────────────────────────────────────────────────
    if (path == null || path.isEmpty) {
      return Image.asset(
        'assets/logo/profile.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Icon(Icons.person, size: iconSize, color: AppColors.grey),
      );
    }

    // ── Firebase Storage HTTPS URL ─────────────────────────────────────────
    if (path.startsWith('http')) {
      if (kIsWeb) {
        return Image.network(
          path,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.person, size: iconSize, color: AppColors.grey),
        );
      }
      return CachedNetworkImage(
        imageUrl: path,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          color: AppColors.lightGrey,
          child: Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        ),
        errorWidget: (_, __, ___) =>
            Icon(Icons.person, size: iconSize, color: AppColors.grey),
      );
    }

    // ── Legacy base64 (migrated users who had base64 stored) ──────────────
    if (path.startsWith('data:image')) {
      try {
        final bytes = base64Decode(path.split(',').last);
        return Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Icon(Icons.person, size: iconSize, color: AppColors.grey),
        );
      } catch (_) {}
    }

    // ── Local file path (guest / unauthenticated user) ─────────────────────
    return Image.file(
      File(path),
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) =>
          Icon(Icons.person, size: iconSize, color: AppColors.grey),
    );
  }
}
