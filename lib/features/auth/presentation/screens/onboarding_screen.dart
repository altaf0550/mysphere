import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/l10n/app_copy.dart';
import 'package:mysphere/core/widgets/animated_button.dart';
import 'package:mysphere/core/widgets/app_text_field.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/modules/domain/app_feature_module.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';

/// Skippable card onboarding: identity → income rhythm → feature packs.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();

  int _page = 0;
  bool _saving = false;
  String? _pickedPhotoPath;
  DateTime? _dob;
  late Set<AppFeatureModule> _modules;
  IncomeCadence _cadence = IncomeCadence.monthly;

  static const _pageCount = 4;

  @override
  void initState() {
    super.initState();
    _modules = {...defaultEnabledModules()};
    final user = ref.read(authControllerProvider).currentUser;
    if (user != null && (user.displayName ?? '').isNotEmpty) {
      _nameController.text = user.displayName!;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _goNext() async {
    if (_page == 0) {
      final name = _nameController.text.trim();
      if (name.isEmpty) {
        final copy = ref.read(appCopyProvider);
        await AppDialogManager.error(
          context,
          title: copy.nameNeededTitle,
          message: copy.nameNeededBody,
        );
        return;
      }
    }
    if (_page >= _pageCount - 1) {
      await _finish(save: true);
      return;
    }
    await _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finish({required bool save}) async {
    if (_saving) return;
    setState(() => _saving = true);

    if (save) {
      final name = _nameController.text.trim();
      if (name.isNotEmpty) {
        await ref
            .read(profileProvider.notifier)
            .save(
              displayName: name,
              email: ref.read(authControllerProvider).currentUser?.email,
              username: _usernameController.text.trim(),
              dateOfBirth: _dob,
              updateUsername: true,
              updateDateOfBirth: _dob != null,
            );
        if (_pickedPhotoPath != null) {
          await ref.read(profileProvider.notifier).setAvatar(_pickedPhotoPath!);
        }
      }
      await ref.read(enabledModulesProvider.notifier).replaceAll(_modules);
      await ref.read(incomeCadenceProvider.notifier).setCadence(_cadence);
    } else {
      // Skip still applies starter A+B defaults so Home stays simple.
      await ref
          .read(enabledModulesProvider.notifier)
          .replaceAll(defaultEnabledModules());
      await ref
          .read(modulesConfiguredProvider.notifier)
          .markConfigured();
    }

    if (!mounted) return;
    setState(() => _saving = false);
    ref.read(needsOnboardingProvider.notifier).state = false;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_page + 1) / _pageCount;
    final copy = ref.watch(appCopyProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: context.borderColor.withValues(
                          alpha: 0.35,
                        ),
                        color: context.inflowColor,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _saving ? null : () => _finish(save: false),
                    child: Text(
                      copy.skip,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _WelcomeIdentityCard(
                    nameController: _nameController,
                    usernameController: _usernameController,
                    photoPath: _pickedPhotoPath,
                    authPhotoUrl: ref.watch(currentUserProvider)?.photoURL,
                    onPickPhoto: _pickPhoto,
                    onNameChanged: () => setState(() {}),
                    copy: copy,
                  ),
                  _DobCard(
                    dob: _dob,
                    onPick: _pickDob,
                    onClear: () => setState(() => _dob = null),
                    copy: copy,
                  ),
                  _CadenceCard(
                    selected: _cadence,
                    onChanged: (c) => setState(() => _cadence = c),
                    copy: copy,
                  ),
                  _ModulesCard(
                    selected: _modules,
                    onToggle: (m, on) => setState(() {
                      if (on) {
                        _modules.add(m);
                      } else {
                        _modules.remove(m);
                      }
                    }),
                    copy: copy,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: AnimatedButton(
                label: _page == _pageCount - 1
                    ? copy.startMySphere
                    : copy.continueLabel,
                isLoading: _saving,
                onPressed: _goNext,
                color: context.inflowColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPhoto() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (image == null) return;
      setState(() => _pickedPhotoPath = image.path);
    } catch (_) {
      if (!mounted) return;
      await AppDialogManager.error(
        context,
        title: 'Photo access',
        message: 'Unable to open gallery. Check permissions in Settings.',
      );
    }
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 25),
      firstDate: DateTime(now.year - 100),
      lastDate: DateTime(now.year - 10),
      helpText: ref.read(appCopyProvider).dobHelp,
    );
    if (picked != null) setState(() => _dob = picked);
  }
}

class _OnboardHeader extends StatelessWidget {
  const _OnboardHeader({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: context.inflowColor,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: context.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _WelcomeIdentityCard extends StatelessWidget {
  const _WelcomeIdentityCard({
    required this.nameController,
    required this.usernameController,
    required this.photoPath,
    required this.authPhotoUrl,
    required this.onPickPhoto,
    required this.onNameChanged,
    required this.copy,
  });

  final TextEditingController nameController;
  final TextEditingController usernameController;
  final String? photoPath;
  final String? authPhotoUrl;
  final VoidCallback onPickPhoto;
  final VoidCallback onNameChanged;
  final AppCopy copy;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OnboardHeader(
            eyebrow: copy.welcomeEyebrow,
            title: copy.welcomeTitle,
            subtitle: copy.welcomeSubtitle,
          ).animate().fadeIn(duration: 280.ms),
          const SizedBox(height: 28),
          Center(
            child: GestureDetector(
              onTap: onPickPhoto,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 108,
                    height: 108,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [context.portfolioColor, context.inflowColor],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: context.portfolioColor.withValues(alpha: 0.22),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: photoPath != null
                          ? Image.file(
                              File(photoPath!),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _AvatarFallback(
                                name: nameController.text,
                                networkUrl: authPhotoUrl,
                              ),
                            )
                          : _AvatarFallback(
                              name: nameController.text,
                              networkUrl: authPhotoUrl,
                            ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 34,
                      height: 34,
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
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Photo optional',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
          ),
          const SizedBox(height: 28),
          AppTextField(
            controller: nameController,
            textCapitalization: TextCapitalization.words,
            labelText: copy.fullNameLabel,
            hintText: 'What should we call you?',
            icon: AppIcons.user,
            iconColor: context.portfolioColor,
            onChanged: (_) => onNameChanged(),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: usernameController,
            labelText: copy.usernameLabel,
            hintText: 'short name, no spaces',
            icon: Icons.alternate_email_rounded,
            iconColor: context.emiColor,
          ),
        ],
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.name, this.networkUrl});

  final String name;
  final String? networkUrl;

  @override
  Widget build(BuildContext context) {
    if (networkUrl != null && networkUrl!.isNotEmpty) {
      return Image.network(
        networkUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _initials(context),
      );
    }
    return _initials(context);
  }

  Widget _initials(BuildContext context) {
    final trimmed = name.trim();
    final initials = trimmed.isEmpty
        ? 'MS'
        : trimmed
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
          fontSize: 36,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DobCard extends StatelessWidget {
  const _DobCard({
    required this.dob,
    required this.onPick,
    required this.onClear,
    required this.copy,
  });

  final DateTime? dob;
  final VoidCallback onPick;
  final VoidCallback onClear;
  final AppCopy copy;

  @override
  Widget build(BuildContext context) {
    final age = dob == null
        ? null
        : () {
            final now = DateTime.now();
            var a = now.year - dob!.year;
            if (now.month < dob!.month ||
                (now.month == dob!.month && now.day < dob!.day)) {
              a -= 1;
            }
            return a;
          }();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OnboardHeader(
            eyebrow: copy.dobEyebrow,
            title: copy.dobTitle,
            subtitle: copy.dobSubtitle,
          ),
          const SizedBox(height: 28),
          CustomCard(
            radius: 24,
            padding: const EdgeInsets.all(18),
            onTap: onPick,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: context.emiColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(AppIcons.calendar, color: context.emiColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        copy.dobHelp,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dob == null
                            ? 'Tap to choose'
                            : '${dob!.day.toString().padLeft(2, '0')}/'
                                  '${dob!.month.toString().padLeft(2, '0')}/'
                                  '${dob!.year}'
                                  '${age == null ? '' : ' · $age years'}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: context.textSecondary),
              ],
            ),
          ),
          if (dob != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: onClear, child: const Text('Clear')),
            ),
          ],
        ],
      ),
    );
  }
}

class _CadenceCard extends StatelessWidget {
  const _CadenceCard({
    required this.selected,
    required this.onChanged,
    required this.copy,
  });

  final IncomeCadence selected;
  final ValueChanged<IncomeCadence> onChanged;
  final AppCopy copy;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OnboardHeader(
            eyebrow: copy.cadenceEyebrow,
            title: copy.cadenceTitle,
            subtitle: copy.cadenceSubtitle,
          ),
          const SizedBox(height: 24),
          for (final c in IncomeCadence.values) ...[
            _ChoiceTile(
              selected: selected == c,
              title: copy.cadenceTitleOf(c),
              subtitle: copy.cadenceSubtitleOf(c),
              accent: context.inflowColor,
              icon: switch (c) {
                IncomeCadence.daily => Icons.wb_sunny_outlined,
                IncomeCadence.weekly => Icons.view_week_outlined,
                IncomeCadence.monthly => Icons.calendar_month_outlined,
              },
              onTap: () => onChanged(c),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _ModulesCard extends StatelessWidget {
  const _ModulesCard({
    required this.selected,
    required this.onToggle,
    required this.copy,
  });

  final Set<AppFeatureModule> selected;
  final void Function(AppFeatureModule module, bool enabled) onToggle;
  final AppCopy copy;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      children: [
        _OnboardHeader(
          eyebrow: copy.modulesEyebrow,
          title: copy.modulesTitle,
          subtitle: copy.modulesSubtitle,
        ),
        const SizedBox(height: 12),
        CustomCard(
          radius: 20,
          padding: const EdgeInsets.all(14),
          color: context.inflowColor.withValues(alpha: 0.08),
          child: Row(
            children: [
              Icon(AppIcons.transactions, color: context.inflowColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  copy.incomeExpense,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final m in AppFeatureModule.values) ...[
          _ModuleToggleTile(
            module: m,
            enabled: selected.contains(m),
            onChanged: (v) => onToggle(m, v),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CustomCard(
      radius: 22,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: selected ? 0.18 : 0.1),
              borderRadius: BorderRadius.circular(14),
              border: selected
                  ? Border.all(color: accent.withValues(alpha: 0.45))
                  : null,
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            selected ? AppIcons.checkCircle : Icons.circle_outlined,
            color: selected ? accent : context.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _ModuleToggleTile extends StatelessWidget {
  const _ModuleToggleTile({
    required this.module,
    required this.enabled,
    required this.onChanged,
  });

  final AppFeatureModule module;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = context.portfolioColor;
    return CustomCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(module.icon, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  module.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  module.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(value: enabled, onChanged: onChanged),
        ],
      ),
    );
  }
}
