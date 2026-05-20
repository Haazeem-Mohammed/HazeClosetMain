import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/widgets.dart';
import '../../core/router.dart';
import '../../viewmodels/viewmodels.dart';

// ─── Sign In ──────────────────────────────────────────────────────
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = Provider.of<AuthViewModel>(context, listen: false);
      if (vm.rememberMe) {
        _emailCtrl.text = vm.savedEmail;
        _passCtrl.text = vm.savedPassword;
      }
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (_, vm, __) => Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),
                Text('Shop Smarter', style: AppTextStyles.heading1),
                const SizedBox(height: 8),
                Text(
                    'Log in to Access Exclusive Deals and Simplify Your Shopping Experience',
                    style: AppTextStyles.bodyLight),
                const SizedBox(height: 32),
                AppTextField(
                    hint: 'Email',
                    prefixIcon: Icons.send_outlined,
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 16),
                AppTextField(
                  hint: 'Password',
                  prefixIcon: Icons.lock_outline,
                  controller: _passCtrl,
                  obscure: vm.obscurePassword,
                  suffixWidget: IconButton(
                    icon: Icon(
                        vm.obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                        color: AppColors.grey),
                    onPressed: vm.toggleObscurePassword,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Checkbox(
                            value: vm.rememberMe,
                            onChanged: (_) => vm.toggleRememberMe(),
                            activeColor: AppColors.primary),
                        Text('Remember Me', style: AppTextStyles.body),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => context.push(AppRoutes.forgetPassword),
                      child: Text('Forget Password?',
                          style: AppTextStyles.body
                              .copyWith(color: AppColors.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                AppButton(
                    text: 'Sign In',
                    isLoading: vm.isLoading,
                    onPressed: () async {
                      if (_emailCtrl.text.trim().isEmpty ||
                          _passCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Please enter your email and password.'),
                                backgroundColor: Colors.red));
                        return;
                      }
                      try {
                        final ok = await vm.signIn(
                            _emailCtrl.text.trim(), _passCtrl.text.trim());
                        if (ok && context.mounted) {
                          context.read<ProfileViewModel>().loadProfile();
                          context.read<WishlistViewModel>().loadWishlist();
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Signed in successfully!'),
                                  backgroundColor: Colors.green));
                          context.go(AppRoutes.main);
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(
                                  e.toString().replaceAll('Exception: ', '')),
                              backgroundColor: Colors.redAccent));
                        }
                      }
                    }),
                const SizedBox(height: 12),
                AppButton(
                    text: 'Create Account',
                    isOutlined: true,
                    onPressed: () => context.push(AppRoutes.createAccount)),
                const SizedBox(height: 24),
                _OrDivider(text: 'Or Sign In With'),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SocialButton(
                        iconPath: 'assets/logo/google-icon.png',
                        onTap: () async {
                          try {
                            final ok = await vm.signInWithGoogle();
                            if (ok && context.mounted) {
                              context.read<ProfileViewModel>().loadProfile();
                              context.read<WishlistViewModel>().loadWishlist();
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Signed in successfully!'),
                                      backgroundColor: Colors.green));
                              context.go(AppRoutes.main);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())));
                            }
                          }
                        }),
                    const SizedBox(width: 16),
                    SocialButton(
                        iconPath: 'assets/logo/facebook-icon.png',
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('Facebook login coming soon...')));
                        }),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Create Account ───────────────────────────────────────────────
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});
  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _firstCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (_, vm, __) => Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.pop()),
                const SizedBox(height: 16),
                Text("Let's Get You Registered", style: AppTextStyles.heading1),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                        child: AppTextField(
                            hint: 'First Name',
                            prefixIcon: Icons.person_outline,
                            controller: _firstCtrl)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: AppTextField(
                            hint: 'Last Name',
                            prefixIcon: Icons.person_outline,
                            controller: _lastCtrl)),
                  ],
                ),
                const SizedBox(height: 16),
                AppTextField(
                    hint: 'Email',
                    prefixIcon: Icons.send_outlined,
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 16),
                AppTextField(
                    hint: 'Phone Number',
                    prefixIcon: Icons.phone_outlined,
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone),
                const SizedBox(height: 16),
                AppTextField(
                    hint: 'Password',
                    prefixIcon: Icons.lock_outline,
                    controller: _passCtrl,
                    obscure: true),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Checkbox(
                        value: vm.agreedToTerms,
                        onChanged: (_) => vm.toggleAgreedToTerms(),
                        activeColor: AppColors.primary),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          text: 'I agree to ',
                          style: AppTextStyles.body,
                          children: [
                            TextSpan(
                                text: 'Privacy Policy',
                                style: AppTextStyles.link),
                            TextSpan(text: ' and ', style: AppTextStyles.body),
                            TextSpan(
                                text: 'Terms of use',
                                style: AppTextStyles.link),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                AppButton(
                    text: 'Create Account',
                    isLoading: vm.isLoading,
                    onPressed: () async {
                      if (_firstCtrl.text.trim().isEmpty ||
                          _lastCtrl.text.trim().isEmpty ||
                          _emailCtrl.text.trim().isEmpty ||
                          _passCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                            content: Text(
                                'Please fill all required fields correctly.'),
                            backgroundColor: Colors.red));
                        return;
                      }
                      try {
                        final ok = await vm.createAccount(
                            _firstCtrl.text.trim(),
                            _lastCtrl.text.trim(),
                            _emailCtrl.text.trim(),
                            _phoneCtrl.text.trim(),
                            _passCtrl.text.trim());
                        if (ok && context.mounted) {
                          context.push(AppRoutes.verifyEmail);
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(
                                  e.toString().replaceAll('Exception: ', '')),
                              backgroundColor: Colors.redAccent));
                        }
                      }
                    }),
                const SizedBox(height: 24),
                _OrDivider(text: 'Or Sign up  With'),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SocialButton(
                        iconPath: 'assets/logo/google-icon.png',
                        onTap: () async {
                          try {
                            final ok = await vm.signInWithGoogle();
                            if (ok && context.mounted) {
                              context.read<ProfileViewModel>().loadProfile();
                              context.read<WishlistViewModel>().loadWishlist();
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Account created and signed in successfully!'),
                                      backgroundColor: Colors.green));
                              context.go(AppRoutes.main);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString())));
                            }
                          }
                        }),
                    const SizedBox(width: 16),
                    SocialButton(
                        iconPath: 'assets/logo/facebook-icon.png',
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('Facebook login coming soon...')));
                        }),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Verify Email ─────────────────────────────────────────────────
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Auto-check for verification status every 3 seconds
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      _checkEmail();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // If the user returns to the app from the Email Client, check immediately
    if (state == AppLifecycleState.resumed) {
      _checkEmail();
    }
  }

  Future<void> _checkEmail() async {
    if (!mounted) return;
    final vm = context.read<AuthViewModel>();
    final isVerified = await vm.checkEmailVerified();

    if (isVerified) {
      _timer?.cancel();
      if (mounted) {
        context.read<ProfileViewModel>().loadProfile();
        context.read<WishlistViewModel>().loadWishlist();
        context.go(AppRoutes.accountCreated);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final userEmail = FirebaseAuth.instance.currentUser?.email ?? 'your email';

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      context.read<AuthViewModel>().logOut();
                      context.go(AppRoutes.signIn);
                    }),
              ),
              const Spacer(),
              Image.asset('assets/images/mail_illustration.png',
                  height: 240,
                  errorBuilder: (_, __, ___) => const Icon(Icons.email_outlined,
                      size: 120, color: AppColors.primary)),
              const SizedBox(height: 32),
              Text('Verify your email address!',
                  style: AppTextStyles.heading2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(userEmail,
                  style: AppTextStyles.body, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                  'We\'ve sent a verification link to your email. Please check your inbox and click the link to verify your account. The app will automatically proceed once verified.',
                  style: AppTextStyles.bodyLight,
                  textAlign: TextAlign.center),
              const Spacer(),
              AppButton(
                  text: 'I have verified (check manually)',
                  isLoading: vm.isLoading,
                  onPressed: () async {
                    final verified = await vm.checkEmailVerified();
                    if (verified) {
                      if (context.mounted) {
                        context.read<ProfileViewModel>().loadProfile();
                        context.read<WishlistViewModel>().loadWishlist();
                        context.go(AppRoutes.accountCreated);
                      }
                    } else if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text(
                              'Email not yet verified. Please check your inbox.')));
                    }
                  }),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  try {
                    await vm.sendVerificationEmail();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Verification email resent!'),
                          backgroundColor: Colors.green));
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(e.toString())));
                    }
                  }
                },
                child: Text('Resend Email',
                    style:
                        AppTextStyles.body.copyWith(color: AppColors.primary)),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Account Created ──────────────────────────────────────────────
class AccountCreatedScreen extends StatelessWidget {
  const AccountCreatedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Image.asset('assets/images/account_created.png',
                  height: 260,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.check_circle_outline,
                      size: 120,
                      color: AppColors.primary)),
              const SizedBox(height: 32),
              Text('Your account successfully created',
                  style: AppTextStyles.heading2, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                  'Congratulations! Your account has been successfully created. You can now explore all the amazing features, start personalizing your experience, and enjoy seamless access to our services. Let\'s get started!',
                  style: AppTextStyles.bodyLight,
                  textAlign: TextAlign.center),
              const Spacer(),
              AppButton(
                  text: 'Continue',
                  onPressed: () => context.go(AppRoutes.main)),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Forget Password ──────────────────────────────────────────────
class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});
  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  final _emailCtrl = TextEditingController();
  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthViewModel>(
      builder: (_, vm, __) => Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => context.pop()),
                const SizedBox(height: 24),
                Text('Forget Password', style: AppTextStyles.heading1),
                const SizedBox(height: 8),
                Text(
                    'No worries! Enter your registered email address, and we\'ll help you reset your password',
                    style: AppTextStyles.bodyLight),
                const SizedBox(height: 40),
                AppTextField(
                    hint: 'Email',
                    prefixIcon: Icons.send_outlined,
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 24),
                AppButton(
                    text: 'Submit',
                    isLoading: vm.isLoading,
                    onPressed: () async {
                      if (_emailCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                            content: Text(
                                'Please enter your email address to proceed.'),
                            backgroundColor: Colors.red));
                        return;
                      }
                      try {
                        final ok =
                            await vm.forgotPassword(_emailCtrl.text.trim());
                        if (ok && context.mounted) {
                          context.push(AppRoutes.emailSent,
                              extra: _emailCtrl.text.trim());
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(
                                  e.toString().replaceAll('Exception: ', '')),
                              backgroundColor: Colors.redAccent));
                        }
                      }
                    }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Email Sent ───────────────────────────────────────────────────
class EmailSentScreen extends StatelessWidget {
  final String email;
  const EmailSentScreen({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => context.go(AppRoutes.signIn)),
              ),
              const Spacer(),
              Image.asset('assets/images/mail_illustration.png',
                  height: 240,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.mark_email_read_outlined,
                      size: 120,
                      color: AppColors.primary)),
              const SizedBox(height: 32),
              Text('Password Reset Email Sent',
                  style: AppTextStyles.heading2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(email.isNotEmpty ? email : '23da2-0476@sltc.ac.lk',
                  style: AppTextStyles.body, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                  'We\'ve sent a password reset link to your email. Please check your inbox and follow the instructions to reset your password',
                  style: AppTextStyles.bodyLight,
                  textAlign: TextAlign.center),
              const Spacer(),
              AppButton(
                  text: 'Done', onPressed: () => context.go(AppRoutes.signIn)),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {},
                child: Text('Resend Email',
                    style:
                        AppTextStyles.body.copyWith(color: AppColors.primary)),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Or Divider ───────────────────────────────────────────────────
class _OrDivider extends StatelessWidget {
  final String text;
  const _OrDivider({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(text, style: AppTextStyles.bodyLight),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}
