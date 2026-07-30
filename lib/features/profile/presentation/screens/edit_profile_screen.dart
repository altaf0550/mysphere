import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/date_utils.dart';
import 'package:mysphere/core/widgets/app_icon_badge.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/profile/domain/entities/user_profile.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';
import 'package:mysphere/features/profile/presentation/widgets/profile_avatar.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bioController = TextEditingController();
  bool _isSaving = false;
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _loadProfile(UserProfile profile) {
    if (_initialized) return;
    _nameController.text = profile.displayName;
    _emailController.text = profile.email ?? '';
    _phoneController.text = profile.phone ?? '';
    _bioController.text = profile.bio ?? '';
    _initialized = true;
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    _loadProfile(profile);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.close),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 100 + bottomInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ProfileHero(
              profile: profile,
              onAvatarTap: () => _showAvatarOptions(context, profile),
            ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05),
            const SizedBox(height: 24),
            _SectionLabel(title: 'Personal Details'),
            CustomCard(
              radius: 24,
              child: Column(
                children: [
                  _ProfileField(
                    controller: _nameController,
                    label: 'Full Name',
                    icon: AppIcons.user,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const Divider(height: 24),
                  _ProfileField(
                    controller: _emailController,
                    label: 'Email',
                    icon: AppIcons.mail,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const Divider(height: 24),
                  _ProfileField(
                    controller: _phoneController,
                    label: 'Phone',
                    icon: AppIcons.phone,
                    keyboardType: TextInputType.phone,
                  ),
                ],
              ),
            ).animate(delay: 80.ms).fadeIn(duration: 300.ms),
            const SizedBox(height: 24),
            _SectionLabel(title: 'About'),
            CustomCard(
              radius: 24,
              child: _ProfileField(
                controller: _bioController,
                label: 'Bio',
                icon: AppIcons.info,
                maxLines: 3,
                hint: 'A short note about your financial goals…',
              ),
            ).animate(delay: 120.ms).fadeIn(duration: 300.ms),
            const SizedBox(height: 24),
            _SectionLabel(title: 'Account'),
            CustomCard(
              radius: 24,
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: AppIconBadge(
                      icon: AppIcons.calendar,
                      accentColor: context.portfolioColor,
                      isActive: true,
                    ),
                    title: const Text('Member Since'),
                    subtitle: Text(
                      profile.isSetup
                          ? AppDateUtils.full(profile.createdAt)
                          : 'Complete your profile to activate',
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: AppIconBadge(
                      icon: AppIcons.wallet,
                      accentColor: context.inflowColor,
                      isActive: true,
                    ),
                    title: const Text('Currency'),
                    subtitle: Text(
                      '${AppConstants.currencyCode} (${AppConstants.currencySymbol})',
                    ),
                  ),
                ],
              ),
            ).animate(delay: 160.ms).fadeIn(duration: 300.ms),
            const SizedBox(height: 28),
            AnimatedButton(
              label: 'Save Profile',
              isLoading: _isSaving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final hostContext = context;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      await AppDialogManager.error(
        hostContext,
        title: 'Name Required',
        message: 'Please enter your full name.',
      );
      return;
    }

    final email = _emailController.text.trim();
    if (email.isNotEmpty && !email.contains('@')) {
      await AppDialogManager.error(
        hostContext,
        title: 'Invalid Email',
        message: 'Please enter a valid email address.',
      );
      return;
    }

    setState(() => _isSaving = true);
    final ok = await ref.read(profileProvider.notifier).save(
          displayName: name,
          email: email.isEmpty ? null : email,
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
          bio: _bioController.text.trim().isEmpty
              ? null
              : _bioController.text.trim(),
        );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (!hostContext.mounted) return;

    if (ok) {
      await AppDialogManager.success(
        hostContext,
        title: 'Profile Saved',
        message: 'Your profile has been updated.',
      );
      if (!hostContext.mounted) return;
      hostContext.pop();
    } else {
      await AppDialogManager.error(
        hostContext,
        title: 'Save Failed',
        message: 'Could not save your profile. Please try again.',
      );
    }
  }

  Future<void> _showAvatarOptions(BuildContext context, UserProfile profile) async {
    await AppDialogManager.showBottomSheet(
      context,
      title: 'Profile Photo',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: AppIconBadge(
                icon: AppIcons.camera,
                accentColor: context.portfolioColor,
                isActive: true,
              ),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(context);
                await _pickAvatar();
              },
            ),
            if (profile.hasAvatar) ...[
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: AppIconBadge(
                  icon: AppIcons.trash,
                  accentColor: context.outflowColor,
                  isActive: true,
                ),
                title: Text(
                  'Remove Photo',
                  style: TextStyle(color: context.outflowColor),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  final ok =
                      await ref.read(profileProvider.notifier).removeAvatar();
                  if (!context.mounted) return;
                  if (ok) {
                    await AppDialogManager.success(
                      context,
                      title: 'Photo Removed',
                    );
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickAvatar() async {
    final hostContext = context;
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (image == null || !hostContext.mounted) return;

      final ok =
          await ref.read(profileProvider.notifier).setAvatar(image.path);
      if (!hostContext.mounted) return;
      if (ok) {
        await AppDialogManager.success(
          hostContext,
          title: 'Photo Updated',
        );
      } else {
        await AppDialogManager.error(
          hostContext,
          title: 'Upload Failed',
          message: 'Could not save the selected photo.',
        );
      }
    } catch (e) {
      if (!hostContext.mounted) return;
      await AppDialogManager.error(
        hostContext,
        title: 'Photo Access',
        message:
            'Unable to access your gallery. Please check app permissions in Settings.',
      );
    }
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.profile,
    required this.onAvatarTap,
  });

  final UserProfile profile;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.portfolioColor.withValues(alpha: context.isDark ? 0.35 : 0.2),
            context.inflowColor.withValues(alpha: context.isDark ? 0.25 : 0.12),
          ],
        ),
        border: Border.all(
          color: context.portfolioColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: [
          ProfileAvatar(
            profile: profile,
            size: 96,
            showEditBadge: true,
            onTap: onAvatarTap,
          ),
          const SizedBox(height: 16),
          Text(
            profile.isSetup ? profile.displayName : 'Your Profile',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            profile.isSetup ? profile.subtitle : AppConstants.tagline,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
            textAlign: TextAlign.center,
          ),
          if (profile.isSetup) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: context.surfaceColor.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    AppIcons.calendar,
                    size: 14,
                    color: context.portfolioColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Member since ${AppDateUtils.dayMonth(profile.createdAt)}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: context.portfolioColor,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.textSecondary,
            ),
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.hint,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      labelText: label,
      hintText: hint,
      icon: icon,
      iconColor: context.portfolioColor,
    );
  }
}
