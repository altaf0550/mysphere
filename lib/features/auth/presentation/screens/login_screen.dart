import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';

enum _LoginStep { identity, password, signup, googleOnly, phoneOtp }

class _PhoneCountry {
  const _PhoneCountry({
    required this.code,
    required this.name,
    required this.dialCode,
    required this.flag,
  });

  final String code;
  final String name;
  final String dialCode;
  final String flag;
}

const _phoneCountries = <_PhoneCountry>[
  _PhoneCountry(code: 'IN', name: 'India', dialCode: '+91', flag: '🇮🇳'),
  _PhoneCountry(
    code: 'US',
    name: 'United States',
    dialCode: '+1',
    flag: '🇺🇸',
  ),
  _PhoneCountry(
    code: 'GB',
    name: 'United Kingdom',
    dialCode: '+44',
    flag: '🇬🇧',
  ),
  _PhoneCountry(code: 'AE', name: 'UAE', dialCode: '+971', flag: '🇦🇪'),
  _PhoneCountry(
    code: 'SA',
    name: 'Saudi Arabia',
    dialCode: '+966',
    flag: '🇸🇦',
  ),
  _PhoneCountry(code: 'SG', name: 'Singapore', dialCode: '+65', flag: '🇸🇬'),
  _PhoneCountry(code: 'AU', name: 'Australia', dialCode: '+61', flag: '🇦🇺'),
  _PhoneCountry(code: 'MY', name: 'Malaysia', dialCode: '+60', flag: '🇲🇾'),
  _PhoneCountry(code: 'PK', name: 'Pakistan', dialCode: '+92', flag: '🇵🇰'),
  _PhoneCountry(code: 'BD', name: 'Bangladesh', dialCode: '+880', flag: '🇧🇩'),
];

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identityController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _otpController = TextEditingController();

  _LoginStep _step = _LoginStep.identity;
  bool _obscure = true;
  bool _loading = false;
  bool _usePhone = false;
  String? _verificationId;
  String _resolvedEmail = '';
  String _resolvedPhone = '';
  _PhoneCountry _selectedCountry = _phoneCountries.first; // IN +91

  bool get _identityValid {
    final text = _identityController.text.trim();
    if (text.isEmpty) return false;
    if (_usePhone) return _nationalPhoneDigits.length >= 7;
    return text.contains('@');
  }

  String get _nationalPhoneDigits {
    return _identityController.text.trim().replaceAll(RegExp(r'\D'), '');
  }

  /// Builds E.164 number for Firebase Phone Auth.
  String _composedPhoneNumber() {
    final raw = _identityController.text.trim().replaceAll(
      RegExp(r'[\s\-\(\)]'),
      '',
    );
    if (raw.startsWith('+')) return raw;

    var national = raw.replaceAll(RegExp(r'\D'), '');
    national = national.replaceFirst(RegExp(r'^0+'), '');

    final dialDigits = _selectedCountry.dialCode.replaceAll('+', '');
    if (national.startsWith(dialDigits) &&
        national.length > dialDigits.length + 6) {
      national = national.substring(dialDigits.length);
    }

    return '${_selectedCountry.dialCode}$national';
  }

  bool get _passwordValid => _passwordController.text.isNotEmpty;

  bool get _signupValid =>
      _nameController.text.trim().isNotEmpty &&
      _passwordController.text.length >= 6;

  @override
  void initState() {
    super.initState();
    _identityController.addListener(_onChanged);
    _passwordController.addListener(_onChanged);
    _nameController.addListener(_onChanged);
    _otpController.addListener(_onChanged);
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _identityController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _otpController.dispose();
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
              if (_step != _LoginStep.identity) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: _loading ? null : _goBack,
                    icon: const Icon(Icons.arrow_back),
                  ),
                ),
                const SizedBox(height: 4),
              ],
              _buildHeader(),
              const SizedBox(height: 28),
              ..._buildStepContent(),
              if (_step == _LoginStep.identity) ...[
                const SizedBox(height: 16),
                _buildDivider(),
                const SizedBox(height: 16),
                _buildGoogleButton(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final (title, subtitle) = switch (_step) {
      _LoginStep.identity => (
        AppConstants.appName,
        'Sign in with email or phone to continue.',
      ),
      _LoginStep.password => (
        'Welcome back',
        'Enter your password for\n$_resolvedEmail',
      ),
      _LoginStep.signup => (
        'Create account',
        'Set up your account for\n$_resolvedEmail',
      ),
      _LoginStep.googleOnly => (
        'Google account found',
        'This email uses Google Sign-In.\nContinue with Google to access $_resolvedEmail',
      ),
      _LoginStep.phoneOtp => (
        'Verify phone',
        'Enter the OTP sent to\n$_resolvedPhone',
      ),
    };

    return Column(
      children: [
        if (_step == _LoginStep.identity)
          Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    gradient: context.brandGradient,
                    boxShadow: [context.softShadow],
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
              )
              .animate()
              .fadeIn(duration: 300.ms)
              .scale(begin: const Offset(0.8, 0.8)),
        if (_step == _LoginStep.identity) const SizedBox(height: 20),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: context.textSecondary),
        ),
      ],
    );
  }

  List<Widget> _buildStepContent() {
    return switch (_step) {
      _LoginStep.identity => _identityStep(),
      _LoginStep.password => _passwordStep(),
      _LoginStep.signup => _signupStep(),
      _LoginStep.googleOnly => _googleOnlyStep(),
      _LoginStep.phoneOtp => _phoneOtpStep(),
    };
  }

  List<Widget> _identityStep() {
    return [
      _AuthModeToggle(
        usePhone: _usePhone,
        enabled: !_loading,
        onChanged: (usePhone) {
          setState(() {
            _usePhone = usePhone;
            _identityController.clear();
          });
        },
      ),
      const SizedBox(height: 16),
      if (_usePhone) ...[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CountryCodeField(
              selected: _selectedCountry,
              enabled: !_loading,
              onChanged: (country) =>
                  setState(() => _selectedCountry = country),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppTextField(
                controller: _identityController,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                labelText: 'Phone',
                hintText: '10-digit number',
                icon: AppIcons.phone,
                iconColor: context.inflowColor,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d\s\-\(\)]')),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'We’ll send OTP to ${_composedPhoneNumber()}',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
        ),
      ] else
        AppTextField(
          controller: _identityController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          labelText: 'Email',
          hintText: 'you@email.com',
          icon: AppIcons.mail,
          iconColor: context.portfolioColor,
        ),
      const SizedBox(height: 20),
      AnimatedButton(
        label: 'Continue',
        isLoading: _loading,
        onPressed: _identityValid ? _onContinue : null,
      ),
    ];
  }

  List<Widget> _passwordStep() {
    return [
      AppTextField(
        controller: _passwordController,
        obscureText: _obscure,
        autofillHints: const [AutofillHints.password],
        labelText: 'Password',
        icon: Icons.lock_outline,
        iconColor: context.warningColor,
        suffixIcon: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(_obscure ? AppIcons.eye : AppIcons.eyeOff),
        ),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: _loading ? null : _resetPassword,
          child: const Text('Forgot password?'),
        ),
      ),
      const SizedBox(height: 8),
      AnimatedButton(
        label: 'Sign In',
        isLoading: _loading,
        onPressed: _passwordValid ? _signInWithPassword : null,
      ),
      const SizedBox(height: 12),
      _buildGoogleButton(label: 'Sign in with Google instead'),
      const SizedBox(height: 8),
      TextButton(
        onPressed: _loading
            ? null
            : () => setState(() {
                _step = _LoginStep.signup;
                _passwordController.clear();
              }),
        child: const Text('Create a new account instead'),
      ),
    ];
  }

  List<Widget> _signupStep() {
    return [
      AppTextField(
        controller: _nameController,
        textCapitalization: TextCapitalization.words,
        labelText: 'Full Name',
        icon: AppIcons.user,
        iconColor: context.portfolioColor,
      ),
      const SizedBox(height: 14),
      AppTextField(
        controller: _passwordController,
        obscureText: _obscure,
        autofillHints: const [AutofillHints.newPassword],
        labelText: 'Password',
        hintText: 'At least 6 characters',
        icon: Icons.lock_outline,
        iconColor: context.warningColor,
        suffixIcon: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(_obscure ? AppIcons.eye : AppIcons.eyeOff),
        ),
      ),
      const SizedBox(height: 20),
      AnimatedButton(
        label: 'Create Account',
        isLoading: _loading,
        onPressed: _signupValid ? _createAccount : null,
      ),
      const SizedBox(height: 12),
      TextButton(
        onPressed: _loading
            ? null
            : () => setState(() {
                _step = _LoginStep.password;
                _passwordController.clear();
              }),
        child: const Text('Already have an account? Sign in'),
      ),
    ];
  }

  List<Widget> _googleOnlyStep() {
    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.accentTint.withValues(
            alpha: context.isDark ? 0.35 : 0.6,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.borderColor),
        ),
        child: Row(
          children: [
            Icon(AppIcons.info, color: context.portfolioColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'No password is set for this email. Use Google to sign in safely.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      _buildGoogleButton(label: 'Continue with Google'),
      const SizedBox(height: 12),
      TextButton(
        onPressed: _loading ? null : _goBack,
        child: const Text('Use a different email'),
      ),
    ];
  }

  List<Widget> _phoneOtpStep() {
    return [
      AppTextField(
        controller: _otpController,
        keyboardType: TextInputType.number,
        maxLength: 6,
        autofocus: true,
        labelText: 'OTP',
        hintText: '6-digit code',
        icon: Icons.pin_outlined,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      ),
      const SizedBox(height: 20),
      AnimatedButton(
        label: 'Verify & Sign In',
        isLoading: _loading,
        onPressed: _otpController.text.trim().length == 6
            ? _verifyPhoneOtp
            : null,
      ),
      const SizedBox(height: 12),
      TextButton(
        onPressed: _loading ? null : _onContinue,
        child: const Text('Resend OTP'),
      ),
    ];
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: context.borderColor)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'or',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
          ),
        ),
        Expanded(child: Divider(color: context.borderColor)),
      ],
    );
  }

  Widget _buildGoogleButton({String label = 'Continue with Google'}) {
    return OutlinedButton(
      onPressed: _loading ? null : _google,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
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
          Text(label),
        ],
      ),
    );
  }

  void _goBack() {
    setState(() {
      _step = _LoginStep.identity;
      _passwordController.clear();
      _nameController.clear();
      _otpController.clear();
      _verificationId = null;
      _resolvedEmail = '';
      _resolvedPhone = '';
    });
  }

  Future<void> _onContinue() async {
    final identity = _identityController.text.trim();
    if (identity.isEmpty) return;

    if (_usePhone) {
      await _startPhoneFlow();
      return;
    }

    if (!identity.contains('@')) {
      await AppDialogManager.error(
        context,
        title: 'Invalid Email',
        message: 'Enter a valid email address, or switch to Phone.',
      );
      return;
    }

    setState(() => _loading = true);
    final lookup = await ref.read(authControllerProvider).lookupEmail(identity);
    if (!mounted) return;
    setState(() => _loading = false);

    _resolvedEmail = identity;
    _passwordController.clear();
    _nameController.clear();

    setState(() {
      _step = switch (lookup.type) {
        EmailAccountType.googleOnly => _LoginStep.googleOnly,
        EmailAccountType.emailPassword => _LoginStep.password,
        EmailAccountType.notFound => _LoginStep.signup,
        EmailAccountType.ambiguous => _LoginStep.password,
      };
    });
  }

  Future<void> _startPhoneFlow() async {
    final phone = _composedPhoneNumber();
    if (!RegExp(r'^\+\d{8,15}$').hasMatch(phone)) {
      await AppDialogManager.error(
        context,
        title: 'Phone Sign-In',
        message: 'Enter a valid mobile number for ${_selectedCountry.name}.',
      );
      return;
    }

    setState(() {
      _loading = true;
      _resolvedPhone = phone;
    });

    final (error, verificationId) = await ref
        .read(authControllerProvider)
        .sendPhoneOtp(phone);

    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      await AppDialogManager.error(
        context,
        title: 'Phone Sign-In',
        message: error,
      );
      return;
    }

    if (ref.read(authControllerProvider).currentUser != null) {
      await _finishAuth(isNew: false);
      return;
    }

    if (verificationId != null) {
      setState(() {
        _verificationId = verificationId;
        _step = _LoginStep.phoneOtp;
        _otpController.clear();
      });
    }
  }

  Future<void> _verifyPhoneOtp() async {
    final code = _otpController.text.trim();
    final verificationId = _verificationId;
    if (verificationId == null || code.length != 6) return;

    setState(() => _loading = true);
    final error = await ref
        .read(authControllerProvider)
        .verifyPhoneOtp(verificationId: verificationId, smsCode: code);
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      await AppDialogManager.error(
        context,
        title: 'Invalid OTP',
        message: error,
      );
      return;
    }

    await _finishAuth(isNew: false);
  }

  Future<void> _signInWithPassword() async {
    setState(() => _loading = true);
    final error = await ref
        .read(authControllerProvider)
        .signInWithEmail(
          email: _resolvedEmail,
          password: _passwordController.text,
        );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      if (error.contains('No account found')) {
        setState(() => _step = _LoginStep.signup);
        return;
      }
      if (error.contains('Incorrect') || error.contains('invalid-credential')) {
        await AppDialogManager.error(
          context,
          title: 'Sign In Failed',
          message:
              '$error\n\nIf you signed up with Google, tap "Sign in with Google instead".',
        );
        return;
      }
      await AppDialogManager.error(
        context,
        title: 'Sign In Failed',
        message: error,
      );
      return;
    }

    await _finishAuth(isNew: false);
  }

  Future<void> _createAccount() async {
    setState(() => _loading = true);
    final error = await ref
        .read(authControllerProvider)
        .registerWithEmail(
          name: _nameController.text,
          email: _resolvedEmail,
          password: _passwordController.text,
        );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      if (error.contains('already exists')) {
        setState(() => _step = _LoginStep.password);
      }
      await AppDialogManager.error(
        context,
        title: 'Sign Up Failed',
        message: error,
      );
      return;
    }

    await _finishAuth(isNew: true);
  }

  Future<void> _google() async {
    setState(() => _loading = true);
    final (error, isNew) = await ref
        .read(authControllerProvider)
        .signInWithGoogleDetailed();
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      await AppDialogManager.error(
        context,
        title: 'Google Sign-In',
        message: error,
      );
      return;
    }

    if (ref.read(authControllerProvider).currentUser == null) return;
    await _finishAuth(isNew: isNew);
  }

  Future<void> _resetPassword() async {
    if (_resolvedEmail.isEmpty) {
      await AppDialogManager.error(
        context,
        title: 'Email Required',
        message: 'Go back and enter your email first.',
      );
      return;
    }

    setState(() => _loading = true);
    final error = await ref
        .read(authControllerProvider)
        .sendPasswordReset(_resolvedEmail);
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      await AppDialogManager.error(
        context,
        title: 'Reset Failed',
        message: error,
      );
      return;
    }

    await AppDialogManager.success(
      context,
      title: 'Reset Link Sent',
      message:
          'We sent a password reset link to $_resolvedEmail. Check your inbox and spam folder.',
    );
  }

  Future<void> _finishAuth({required bool isNew}) async {
    if (isNew) {
      ref.read(needsOnboardingProvider.notifier).state = true;
      if (mounted) context.go('/onboarding');
    } else if (mounted) {
      context.go('/home');
    }
  }
}

class _AuthModeToggle extends StatelessWidget {
  const _AuthModeToggle({
    required this.usePhone,
    required this.onChanged,
    this.enabled = true,
  });

  final bool usePhone;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.isDark
            ? const Color(0xFF182536)
            : const Color(0xFFF3F6FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeChip(
              label: 'Email',
              selected: !usePhone,
              enabled: enabled,
              onTap: () => onChanged(false),
            ),
          ),
          Expanded(
            child: _ModeChip(
              label: 'Phone',
              selected: usePhone,
              enabled: enabled,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.inflowColor : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: selected ? Colors.white : context.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _CountryCodeField extends StatelessWidget {
  const _CountryCodeField({
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final _PhoneCountry selected;
  final ValueChanged<_PhoneCountry> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Code',
          filled: true,
          fillColor: context.isDark
              ? const Color(0xFF182536)
              : const Color(0xFFFDFEFF),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 4,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: context.borderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: context.inflowColor, width: 1.4),
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<_PhoneCountry>(
            value: selected,
            isExpanded: true,
            isDense: true,
            borderRadius: BorderRadius.circular(14),
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
            onChanged: enabled
                ? (value) {
                    if (value != null) onChanged(value);
                  }
                : null,
            items: _phoneCountries
                .map(
                  (country) => DropdownMenuItem(
                    value: country,
                    child: Text(
                      '${country.flag} ${country.dialCode}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList(),
            selectedItemBuilder: (context) {
              return _phoneCountries
                  .map(
                    (country) => Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${country.flag} ${country.dialCode}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList();
            },
          ),
        ),
      ),
    );
  }
}
