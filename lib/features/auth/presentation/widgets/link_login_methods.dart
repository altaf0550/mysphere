import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';

class _PhoneCountry {
  const _PhoneCountry({
    required this.code,
    required this.dialCode,
    required this.flag,
  });

  final String code;
  final String dialCode;
  final String flag;
}

const _phoneCountries = <_PhoneCountry>[
  _PhoneCountry(code: 'IN', dialCode: '+91', flag: '🇮🇳'),
  _PhoneCountry(code: 'US', dialCode: '+1', flag: '🇺🇸'),
  _PhoneCountry(code: 'GB', dialCode: '+44', flag: '🇬🇧'),
  _PhoneCountry(code: 'AE', dialCode: '+971', flag: '🇦🇪'),
  _PhoneCountry(code: 'SA', dialCode: '+966', flag: '🇸🇦'),
  _PhoneCountry(code: 'SG', dialCode: '+65', flag: '🇸🇬'),
  _PhoneCountry(code: 'AU', dialCode: '+61', flag: '🇦🇺'),
  _PhoneCountry(code: 'MY', dialCode: '+60', flag: '🇲🇾'),
  _PhoneCountry(code: 'PK', dialCode: '+92', flag: '🇵🇰'),
  _PhoneCountry(code: 'BD', dialCode: '+880', flag: '🇧🇩'),
];

Future<void> showLinkPhoneSheet(BuildContext context, WidgetRef ref) {
  return AppDialogManager.showBottomSheet<void>(
    context,
    title: 'Add phone number',
    child: const _LinkPhoneSheet(),
  );
}

Future<void> showLinkEmailSheet(BuildContext context, WidgetRef ref) {
  return AppDialogManager.showBottomSheet<void>(
    context,
    title: 'Add email login',
    child: const _LinkEmailSheet(),
  );
}

class _LinkPhoneSheet extends ConsumerStatefulWidget {
  const _LinkPhoneSheet();

  @override
  ConsumerState<_LinkPhoneSheet> createState() => _LinkPhoneSheetState();
}

class _LinkPhoneSheetState extends ConsumerState<_LinkPhoneSheet> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  _PhoneCountry _country = _phoneCountries.first;
  String? _verificationId;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_onChanged);
    _otpController.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _phoneController.removeListener(_onChanged);
    _otpController.removeListener(_onChanged);
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  String get _nationalDigits =>
      _phoneController.text.trim().replaceAll(RegExp(r'\D'), '');

  bool get _canSendOtp => _nationalDigits.length >= 7 && !_loading;

  String get _composedPhone {
    var national = _nationalDigits.replaceFirst(RegExp(r'^0+'), '');
    final dial = _country.dialCode.replaceAll('+', '');
    if (national.startsWith(dial) && national.length > dial.length + 6) {
      national = national.substring(dial.length);
    }
    return '${_country.dialCode}$national';
  }

  @override
  Widget build(BuildContext context) {
    final awaitingOtp = _verificationId != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            awaitingOtp
                ? 'Enter the 6-digit code sent to $_composedPhone'
                : 'Link a mobile number to this account so you can sign in with OTP later.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          if (!awaitingOtp) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CountryCodeButton(
                  country: _country,
                  enabled: !_loading,
                  onChanged: (value) => setState(() => _country = value),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppTextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    autofocus: true,
                    labelText: 'Phone',
                    hintText: '10-digit number',
                    icon: AppIcons.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[\d\s\-\(\)]'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _nationalDigits.isEmpty
                  ? 'Choose the country code, then enter your number.'
                  : 'OTP will be sent to $_composedPhone',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
            ),
            const SizedBox(height: 18),
            AnimatedButton(
              label: 'Send OTP',
              isLoading: _loading,
              onPressed: _canSendOtp ? _sendOtp : null,
            ),
          ] else ...[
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
            const SizedBox(height: 18),
            AnimatedButton(
              label: 'Verify & Link',
              isLoading: _loading,
              onPressed: _otpController.text.trim().length == 6
                  ? _confirmOtp
                  : null,
            ),
            TextButton(
              onPressed: _loading
                  ? null
                  : () => setState(() {
                      _verificationId = null;
                      _otpController.clear();
                    }),
              child: const Text('Change number'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _sendOtp() async {
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final (error, verificationId) = await ref
        .read(authControllerProvider)
        .sendLinkPhoneOtp(_composedPhone);
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      await AppDialogManager.error(context, title: 'Add Phone', message: error);
      return;
    }

    if (verificationId == null) {
      await _onLinked();
      return;
    }

    setState(() {
      _verificationId = verificationId;
      _otpController.clear();
    });
  }

  Future<void> _confirmOtp() async {
    final verificationId = _verificationId;
    if (verificationId == null) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final error = await ref
        .read(authControllerProvider)
        .confirmLinkPhoneOtp(
          verificationId: verificationId,
          smsCode: _otpController.text.trim(),
          phone: _composedPhone,
        );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      await AppDialogManager.error(context, title: 'Add Phone', message: error);
      return;
    }

    await _onLinked();
  }

  Future<void> _onLinked() async {
    final phone = ref.read(authControllerProvider).linkedPhone;
    if (phone != null) {
      final profile = ref.read(profileProvider);
      await ref
          .read(profileProvider.notifier)
          .save(
            displayName: profile.displayName.isEmpty
                ? (ref.read(authControllerProvider).currentUser?.displayName ??
                      'My Sphere User')
                : profile.displayName,
            email:
                profile.email ?? ref.read(authControllerProvider).linkedEmail,
            phone: phone,
            bio: profile.bio,
          );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    await AppDialogManager.success(
      context,
      title: 'Phone linked',
      message: 'You can now sign in with this phone on the same account.',
    );
  }
}

class _CountryCodeButton extends StatelessWidget {
  const _CountryCodeButton({
    required this.country,
    required this.onChanged,
    required this.enabled,
  });

  final _PhoneCountry country;
  final ValueChanged<_PhoneCountry> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      child: Material(
        color: context.isDark
            ? const Color(0xFF182536)
            : const Color(0xFFFDFEFF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: context.borderColor),
        ),
        child: PopupMenuButton<_PhoneCountry>(
          enabled: enabled,
          tooltip: 'Country code',
          initialValue: country,
          offset: const Offset(0, 52),
          onSelected: onChanged,
          itemBuilder: (context) {
            return _phoneCountries
                .map(
                  (item) => PopupMenuItem<_PhoneCountry>(
                    value: item,
                    child: Text(
                      '${item.flag}  ${item.dialCode}  ${item.code}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${country.flag} ${country.dialCode}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: context.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkEmailSheet extends ConsumerStatefulWidget {
  const _LinkEmailSheet();

  @override
  ConsumerState<_LinkEmailSheet> createState() => _LinkEmailSheetState();
}

class _LinkEmailSheetState extends ConsumerState<_LinkEmailSheet> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_onChanged);
    _passwordController.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _emailController.removeListener(_onChanged);
    _passwordController.removeListener(_onChanged);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emailOk = _emailController.text.trim().contains('@');
    final passwordOk = _passwordController.text.length >= 6;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Add an email and password so you can sign in without OTP. '
            'We’ll send a verification email.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            labelText: 'Email',
            hintText: 'you@email.com',
            icon: AppIcons.mail,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: _passwordController,
            obscureText: _obscure,
            labelText: 'Password',
            icon: Icons.lock_outline,
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(_obscure ? AppIcons.eye : AppIcons.eyeOff),
            ),
          ),
          const SizedBox(height: 16),
          AnimatedButton(
            label: 'Verify & Link Email',
            isLoading: _loading,
            onPressed: emailOk && passwordOk && !_loading ? _link : null,
          ),
        ],
      ),
    );
  }

  Future<void> _link() async {
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final error = await ref
        .read(authControllerProvider)
        .linkEmailPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      await AppDialogManager.error(context, title: 'Add Email', message: error);
      return;
    }

    final email = ref.read(authControllerProvider).linkedEmail;
    final profile = ref.read(profileProvider);
    await ref
        .read(profileProvider.notifier)
        .save(
          displayName: profile.displayName.isEmpty
              ? (ref.read(authControllerProvider).currentUser?.displayName ??
                    'My Sphere User')
              : profile.displayName,
          email: email,
          phone: profile.phone ?? ref.read(authControllerProvider).linkedPhone,
          bio: profile.bio,
        );

    if (!mounted) return;
    Navigator.of(context).pop();
    await AppDialogManager.success(
      context,
      title: 'Email linked',
      message:
          'Check your inbox to verify the email. You can now sign in with email on this account.',
    );
  }
}
