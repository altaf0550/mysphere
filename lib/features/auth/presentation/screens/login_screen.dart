import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isRegister = false;
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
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
              Text(
                AppConstants.appName,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ).animate().fadeIn(duration: 300.ms),
              const SizedBox(height: 8),
              Text(
                AppConstants.tagline,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                _isRegister
                    ? 'Create your account to sync securely with Firebase.'
                    : 'Sign in to continue to your money manager.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
              const SizedBox(height: 36),
              if (_isRegister) ...[
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(AppIcons.user),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(AppIcons.mail),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _passwordController,
                obscureText: _obscure,
                autofillHints: _isRegister
                    ? const [AutofillHints.newPassword]
                    : const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(_obscure ? AppIcons.eye : AppIcons.eyeOff),
                  ),
                ),
              ),
              if (!_isRegister) ...[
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
                label: _isRegister ? 'Create Account' : 'Sign In',
                isLoading: _loading,
                onPressed: _submit,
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
              OutlinedButton.icon(
                onPressed: _loading ? null : _google,
                icon: const Icon(Icons.g_mobiledata, size: 28),
                label: const Text('Continue with Google'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  foregroundColor: context.textPrimary,
                  side: BorderSide(color: context.borderColor),
                ),
              ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: _loading
                    ? null
                    : () => setState(() => _isRegister = !_isRegister),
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
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      await AppDialogManager.error(
        context,
        title: 'Missing Details',
        message: 'Enter email and password to continue.',
      );
      return;
    }
    if (_isRegister && _nameController.text.trim().isEmpty) {
      await AppDialogManager.error(
        context,
        title: 'Name Required',
        message: 'Enter your name to create an account.',
      );
      return;
    }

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
      await AppDialogManager.error(context, title: 'Auth Failed', message: error);
      return;
    }
    if (mounted) context.go('/home');
  }

  Future<void> _google() async {
    setState(() => _loading = true);
    final error = await ref.read(authControllerProvider).signInWithGoogle();
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      await AppDialogManager.error(context, title: 'Google Sign-In', message: error);
      return;
    }
    if (mounted && ref.read(authControllerProvider).currentUser != null) {
      context.go('/home');
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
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
      await AppDialogManager.error(context, title: 'Reset Failed', message: error);
    } else {
      await AppDialogManager.success(
        context,
        title: 'Email Sent',
        message: 'Check your inbox for a password reset link.',
      );
    }
  }
}
