import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameController = TextEditingController();
  bool _saving = false;
  String? _pickedPhotoPath;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).currentUser;
    if (user != null && (user.displayName ?? '').isNotEmpty) {
      _nameController.text = user.displayName!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final photoUrl = user?.photoURL;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Welcome to ${AppConstants.appName}!',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(duration: 300.ms),
              const SizedBox(height: 8),
              Text(
                'Let\'s set up your profile to get started.',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: context.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              Center(
                    child: GestureDetector(
                      onTap: _pickPhoto,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  context.portfolioColor,
                                  context.inflowColor,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: context.portfolioColor.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 20,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: _pickedPhotoPath != null
                                  ? Image.asset(
                                      _pickedPhotoPath!,
                                      fit: BoxFit.cover,
                                      width: 120,
                                      height: 120,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              _avatarFallback(
                                                context,
                                                photoUrl,
                                              ),
                                    )
                                  : _avatarFallback(context, photoUrl),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: context.portfolioColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: context.surfaceColor,
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                AppIcons.camera,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .animate(delay: 100.ms)
                  .fadeIn(duration: 300.ms)
                  .scale(begin: const Offset(0.9, 0.9)),
              const SizedBox(height: 12),
              Text(
                'Add a photo (optional)',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
              ),
              const SizedBox(height: 32),
              AppTextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                labelText: 'Your Name',
                hintText: 'What should we call you?',
                icon: AppIcons.user,
                iconColor: context.portfolioColor,
              ),
              const SizedBox(height: 36),
              AnimatedButton(
                label: 'Continue',
                isLoading: _saving,
                onPressed: _save,
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _saving ? null : () => _finish(),
                child: Text(
                  'Skip for now',
                  style: TextStyle(color: context.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatarFallback(BuildContext context, String? photoUrl) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      return Image.network(
        photoUrl,
        fit: BoxFit.cover,
        width: 120,
        height: 120,
        errorBuilder: (context, error, stackTrace) => _initialsWidget(context),
      );
    }
    return _initialsWidget(context);
  }

  Widget _initialsWidget(BuildContext context) {
    final name = _nameController.text.trim();
    final initials = name.isEmpty
        ? 'MS'
        : name
              .split(RegExp(r'\s+'))
              .map((w) => w.isEmpty ? '' : w[0])
              .take(2)
              .join()
              .toUpperCase();
    return Center(
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 42,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (image == null) return;
      setState(() => _pickedPhotoPath = image.path);
    } catch (e) {
      if (!mounted) return;
      await AppDialogManager.error(
        context,
        title: 'Photo Access',
        message: 'Unable to access gallery. Check permissions in Settings.',
      );
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      await AppDialogManager.error(
        context,
        title: 'Name Required',
        message: 'Please enter your name to continue.',
      );
      return;
    }

    setState(() => _saving = true);
    await ref
        .read(profileProvider.notifier)
        .save(
          displayName: name,
          email: ref.read(authControllerProvider).currentUser?.email,
        );

    if (_pickedPhotoPath != null) {
      await ref.read(profileProvider.notifier).setAvatar(_pickedPhotoPath!);
    }

    if (!mounted) return;
    setState(() => _saving = false);
    _finish();
  }

  void _finish() {
    ref.read(needsOnboardingProvider.notifier).state = false;
    context.go('/home');
  }
}
