import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailPhoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isRegister = false;
  bool _obscure = true;
  bool _loading = false;

  bool get _isPhone {
    final text = _emailPhoneController.text.trim();
    if (text.isEmpty) return false;
    return text.startsWith('+') || RegExp(r'^\d{7,}$').hasMatch(text);
  }

  bool get _formValid {
    final identity = _emailPhoneController.text.trim();
    final password = _passwordController.text;
    if (identity.isEmpty) return false;
    if (_isPhone) return true;
    if (password.isEmpty) return false;
    if (_isRegister && _nameController.text.trim().isEmpty) return false;
    return true;
  }

  @override
  void initState() {
    super.initState();
    _emailPhoneController.addListener(_onChanged);
    _passwordController.addListener(_onChanged);
    _nameController.addListener(_onChanged);
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _emailPhoneController.removeListener(_onChanged);
    _passwordController.removeListener(_onChanged);
    _nameController.removeListener(_onChanged);
    _emailPhoneController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    gradient: context.brandGradient,
                    boxShadow: [
                      context.softShadow,
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        width: 88,
                        height: 88,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.8, 0.8)),
              const SizedBox(height: 20),
              Text(
                AppConstants.appName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                AppConstants.tagline,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                _isRegister
                    ? 'Create your account to get started.'
                    : 'Sign in to continue.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
              const SizedBox(height: 32),
              if (_isRegister) ...[
                const SizedBox(height: 6),
                AppTextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  labelText: 'Full Name',
                  icon: AppIcons.user,
                  iconColor: context.portfolioColor,
                ),
                const SizedBox(height: 14),
              ],
              AppTextField(
                controller: _emailPhoneController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email, AutofillHints.telephoneNumber],
                labelText: 'Email or Phone',
                hintText: 'you@email.com or +91XXXXXXXXXX',
                icon: _isPhone ? AppIcons.phone : AppIcons.mail,
                iconColor: _isPhone ? context.inflowColor : context.portfolioColor,
              ),
              if (!_isPhone) ...[
                const SizedBox(height: 14),
                AppTextField(
                  controller: _passwordController,
                  obscureText: _obscure,
                  autofillHints: _isRegister
                      ? const [AutofillHints.newPassword]
                      : const [AutofillHints.password],
                  labelText: 'Password',
                  icon: Icons.lock_outline,
                  iconColor: context.warningColor,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(_obscure ? AppIcons.eye : AppIcons.eyeOff),
                  ),
                ),
              ],
              if (!_isRegister && !_isPhone) ...[
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _loading ? null : _resetPassword,
                    child: const Text('Forgot password?'),
                  ),
                ),
              ] else
                const SizedBox(height: 20),
              AnimatedButton(
                label: _isPhone
                    ? 'Send OTP'
                    : (_isRegister ? 'Create Account' : 'Sign In'),
                isLoading: _loading,
                onPressed: _formValid ? _submit : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Divider(color: context.borderColor)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'or',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textSecondary,
                          ),
                    ),
                  ),
                  Expanded(child: Divider(color: context.borderColor)),
                ],
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _loading ? null : _google,
                style: OutlinedButton.styleFrom(
                  backgroundColor: context.surfaceElevatedColor,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: context.surfaceColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.borderColor),
                      ),
                      alignment: Alignment.center,
                      child: SvgPicture.asset(
                        'assets/images/google_logo.svg',
                        width: 18,
                        height: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('Continue with Google'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() {
                          _isRegister = !_isRegister;
                          _passwordController.clear();
                        }),
                child: Text(
                  _isRegister
                      ? 'Already have an account? Sign in'
                      : 'New here? Create an account',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_isPhone) {
      await _phoneSignIn();
      return;
    }

    final email = _emailPhoneController.text.trim();
    final password = _passwordController.text;

    setState(() => _loading = true);
    final auth = ref.read(authControllerProvider);
    final error = _isRegister
        ? await auth.registerWithEmail(
            name: _nameController.text,
            email: email,
            password: password,
          )
        : await auth.signInWithEmail(email: email, password: password);
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      await AppDialogManager.error(context,
          title: 'Auth Failed', message: error);
      return;
    }
    if (mounted) context.go('/home');
  }

  Future<void> _phoneSignIn() async {
    final phone = _emailPhoneController.text.trim();
    setState(() => _loading = true);

    final error = await ref.read(authControllerProvider).signInWithPhone(
      phone: phone,
      onCodeSent: (verificationId) async {
        return _showOtpDialog();
      },
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      await AppDialogManager.error(context,
          title: 'Phone Sign-In', message: error);
      return;
    }
    if (mounted && ref.read(authControllerProvider).currentUser != null) {
      context.go('/home');
    }
  }

  Future<String?> _showOtpDialog() async {
    final otpController = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter OTP'),
        content: TextField(
          controller: otpController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          autofocus: true,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            hintText: '6-digit code',
            counterText: '',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, otpController.text.trim()),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    otpController.dispose();
    return result;
  }

  Future<void> _google() async {
    setState(() => _loading = true);
    final (error, isNew) =
        await ref.read(authControllerProvider).signInWithGoogleDetailed();
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      await AppDialogManager.error(context,
          title: 'Google Sign-In', message: error);
      return;
    }

    if (ref.read(authControllerProvider).currentUser == null) return;

    if (isNew) {
      ref.read(needsOnboardingProvider.notifier).state = true;
      if (mounted) context.go('/onboarding');
    } else {
      if (mounted) context.go('/home');
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailPhoneController.text.trim();
    if (email.isEmpty || _isPhone) {
      await AppDialogManager.error(
        context,
        title: 'Email Required',
        message: 'Enter your email first, then tap Forgot password.',
      );
      return;
    }
    final error =
        await ref.read(authControllerProvider).sendPasswordReset(email);
    if (!mounted) return;
    if (error != null) {
      await AppDialogManager.error(context,
          title: 'Reset Failed', message: error);
    } else {
      await AppDialogManager.success(
        context,
        title: 'Email Sent',
        message: 'Check your inbox for a password reset link.',
      );
    }
  }
}
