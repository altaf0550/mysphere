import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/app_icon_badge.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/auth/presentation/widgets/link_login_methods.dart';
import 'package:mysphere/features/goals/presentation/providers/sinking_fund_provider.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/modules/presentation/providers/feature_modules_provider.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';
import 'package:mysphere/features/profile/presentation/widgets/profile_avatar.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final user = ref.watch(currentUserProvider);
    final auth = ref.watch(authControllerProvider);
    final lends = ref.watch(lendRecordsProvider);
    final funds = ref.watch(sinkingFundsProvider);
    final portfolio = ref.watch(portfolioSummaryProvider);
    final money = ref.watch(currencyFormatterProvider);
    final completion = ref.watch(profileCompletionProvider);
    final lendOn = ref.watch(moduleLendEnabledProvider);
    final investOn = ref.watch(moduleInvestmentsEnabledProvider);
    final goalsOn = ref.watch(moduleGoalsEnabledProvider);
    final reportsOn = ref.watch(moduleReportsEnabledProvider);

    final linkedEmail = auth.linkedEmail ?? user?.email;
    final linkedPhone = auth.linkedPhone;
    final hasEmail = auth.hasEmailProvider;
    final hasPhone = auth.hasPhoneProvider;

    final lendSubtitle = lends.maybeWhen(
      data: (records) => records.isEmpty
          ? 'Track who owes you and what you owe'
          : '${records.length} active records',
      orElse: () => 'Track who owes you and what you owe',
    );
    final fundsSubtitle = funds.maybeWhen(
      data: (items) => items.isEmpty
          ? 'Plan future savings goals'
          : '${items.length} active funds',
      orElse: () => 'Plan future savings goals',
    );
    final portfolioSubtitle = portfolio.maybeWhen(
      data: (data) => data.investments.isEmpty
          ? 'Mutual funds, stocks, SIPs, chit funds'
          : money.format(data.totalValue),
      orElse: () => 'Mutual funds, stocks, SIPs, chit funds',
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.scrollBottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profile',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Account, tools, settings, and help in one place.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: context.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _TopShortcut(
                    icon: AppIcons.settings,
                    label: 'Settings',
                    accent: context.portfolioColor,
                    onTap: () => context.push('/settings'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              CustomCard(
                radius: 28,
                showAccent: true,
                onTap: () => context.push('/profile/edit'),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ProfileAvatar(profile: profile, size: 76),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.isSetup
                                    ? profile.displayName
                                    : (user?.displayName ??
                                          'Set up your profile'),
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                linkedEmail ?? linkedPhone ?? profile.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: context.textSecondary),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: context.surfaceColor.withValues(
                                    alpha: 0.9,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  profile.isSetup
                                      ? 'Profile $completion% complete'
                                      : 'Complete profile setup',
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 52,
                          height: 52,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: completion / 100,
                                strokeWidth: 4,
                                backgroundColor: context.surfaceColor
                                    .withValues(alpha: 0.35),
                                color: context.inflowColor,
                              ),
                              Text(
                                '$completion%',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        if (investOn)
                          Expanded(
                            child: _ProfileStat(
                              label: 'Portfolio',
                              value: portfolio.maybeWhen(
                                data: (data) => money.format(
                                  data.totalValue,
                                  compact: true,
                                ),
                                orElse: () => '—',
                              ),
                            ),
                          ),
                        if (lendOn)
                          Expanded(
                            child: _ProfileStat(
                              label: 'Lend / Borrow',
                              value: lends.maybeWhen(
                                data: (records) => '${records.length}',
                                orElse: () => '—',
                              ),
                            ),
                          ),
                        if (goalsOn)
                          Expanded(
                            child: _ProfileStat(
                              label: 'Goals',
                              value: funds.maybeWhen(
                                data: (items) => '${items.length}',
                                orElse: () => '—',
                              ),
                            ),
                          ),
                        if (!investOn && !lendOn && !goalsOn)
                          const Expanded(
                            child: _ProfileStat(
                              label: 'Setup',
                              value: 'Simple',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 280.ms),
              if (lendOn || investOn || goalsOn || reportsOn) ...[
                const SizedBox(height: 24),
                _SectionTitle(
                  title: 'Finance Hub',
                  subtitle:
                      'Only the areas you turned on. Change anytime in Settings.',
                ),
                CustomCard(
                  radius: 24,
                  child: Column(
                    children: [
                      if (lendOn)
                        _NavigationTile(
                          icon: AppIcons.lend,
                          accent: context.inflowColor,
                          title: 'Split & Lend Tracker',
                          subtitle: lendSubtitle,
                          onTap: () => context.push('/lend'),
                        ),
                      if (lendOn && (investOn || goalsOn || reportsOn))
                        const Divider(height: 1),
                      if (investOn)
                        _NavigationTile(
                          icon: AppIcons.portfolio,
                          accent: context.portfolioColor,
                          title: 'Investment Portfolio',
                          subtitle: portfolioSubtitle,
                          value: portfolio.maybeWhen(
                            data: (data) => data.investments.isEmpty
                                ? 'Open'
                                : '${data.investments.length} items',
                            orElse: () => 'Open',
                          ),
                          onTap: () => context.push('/investments'),
                        ),
                      if (investOn && (goalsOn || reportsOn))
                        const Divider(height: 1),
                      if (goalsOn)
                        _NavigationTile(
                          icon: AppIcons.piggyBank,
                          accent: context.warningColor,
                          title: 'Sinking Funds',
                          subtitle: fundsSubtitle,
                          value: 'Open',
                          onTap: () => context.push('/sinking-funds'),
                        ),
                      if (goalsOn && reportsOn) const Divider(height: 1),
                      if (reportsOn)
                        _NavigationTile(
                          icon: AppIcons.receipt,
                          accent: context.inflowColor,
                          title: 'Statement & audit',
                          subtitle: 'Bank-style statement and month-end PDF',
                          value: 'Open',
                          onTap: () => context.push('/reports'),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              _SectionTitle(
                title: 'Tools',
                subtitle: 'Calculators you can use without saving a record.',
              ),
              CustomCard(
                radius: 24,
                child: Column(
                  children: [
                    _NavigationTile(
                      icon: AppIcons.calculator,
                      accent: context.inflowColor,
                      title: 'Interest calculator',
                      subtitle: 'Simple interest · local ₹ or bank %',
                      value: 'Open',
                      onTap: () => context.push('/tools/interest'),
                    ),
                    const Divider(height: 1),
                    _NavigationTile(
                      icon: AppIcons.tools,
                      accent: context.portfolioColor,
                      title: 'All tools',
                      subtitle: 'Everyday money calculators',
                      value: 'Open',
                      onTap: () => context.push('/tools'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle(
                title: 'Login methods',
                subtitle:
                    'Link email and phone to the same account so you never create a duplicate.',
              ),
              CustomCard(
                radius: 24,
                child: Column(
                  children: [
                    _LoginMethodTile(
                      icon: AppIcons.mail,
                      accent: context.portfolioColor,
                      title: 'Email',
                      subtitle: hasEmail
                          ? (linkedEmail ?? 'Linked')
                          : 'Not linked yet',
                      status: hasEmail
                          ? (user?.emailVerified == true
                                ? 'Verified'
                                : 'Linked')
                          : 'Add',
                      onTap: hasEmail
                          ? (user?.emailVerified == true
                                ? null
                                : () async {
                                    final error = await ref
                                        .read(authControllerProvider)
                                        .resendEmailVerification();
                                    if (!context.mounted) return;
                                    if (error != null) {
                                      await AppDialogManager.error(
                                        context,
                                        title: 'Verification',
                                        message: error,
                                      );
                                      return;
                                    }
                                    await AppDialogManager.success(
                                      context,
                                      title: 'Email sent',
                                      message:
                                          'Check your inbox and verify the email address.',
                                    );
                                  })
                          : () => showLinkEmailSheet(context, ref),
                    ),
                    const Divider(height: 1),
                    _LoginMethodTile(
                      icon: AppIcons.phone,
                      accent: context.inflowColor,
                      title: 'Phone',
                      subtitle: hasPhone
                          ? (linkedPhone ?? 'Linked')
                          : 'Not linked yet',
                      status: hasPhone ? 'Verified' : 'Add',
                      onTap: hasPhone
                          ? null
                          : () => showLinkPhoneSheet(context, ref),
                    ),
                    const Divider(height: 1),
                    _LoginMethodTile(
                      icon: Icons.info_outline,
                      accent: context.warningColor,
                      title: 'Why link both?',
                      subtitle:
                          'Signing in with a new method without linking creates a separate empty account.',
                      status: 'Tip',
                      onTap: () => AppDialogManager.show(
                        context,
                        const AppDialogConfig(
                          title: 'Keep one account',
                          message:
                              'If you first signed in with email, add phone here (with OTP).\n\n'
                              'If you first signed in with phone, add email here.\n\n'
                              'After linking, both methods open the same money data.',
                          type: AppDialogType.info,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle(
                title: 'Account',
                subtitle: 'Your app identity and sign-in information.',
              ),
              CustomCard(
                radius: 24,
                child: Column(
                  children: [
                    _InfoTile(
                      icon: AppIcons.info,
                      accent: context.inflowColor,
                      title: 'App',
                      subtitle: AppConstants.appName,
                    ),
                    const Divider(height: 1),
                    _InfoTile(
                      icon: AppIcons.mail,
                      accent: context.portfolioColor,
                      title: 'Signed in as',
                      subtitle:
                          linkedEmail ??
                          linkedPhone ??
                          user?.uid ??
                          'Not signed in',
                    ),
                    const Divider(height: 1),
                    _NavigationTile(
                      icon: Icons.logout,
                      accent: Theme.of(context).colorScheme.error,
                      title: 'Sign Out',
                      subtitle: 'Log out of your current account',
                      titleColor: Theme.of(context).colorScheme.error,
                      onTap: () async {
                        final ok = await AppDialogManager.confirm(
                          context,
                          title: 'Sign Out?',
                          message: 'You can sign back in anytime.',
                          confirmLabel: 'Sign Out',
                        );
                        if (ok != true || !context.mounted) return;
                        await ref.read(authControllerProvider).signOut();
                        if (context.mounted) context.go('/login');
                      },
                    ),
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

class _TopShortcut extends StatelessWidget {
  const _TopShortcut({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
        ),
      ],
    );
  }
}

class _NavigationTile extends StatelessWidget {
  const _NavigationTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.value,
    this.titleColor,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? value;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: AppIconBadge(icon: icon, accentColor: accent, isActive: true),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: titleColor,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: context.textSecondary,
          height: 1.4,
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (value != null)
            Text(
              value!,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: context.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          Icon(AppIcons.chevronRight, color: context.textSecondary),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _LoginMethodTile extends StatelessWidget {
  const _LoginMethodTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.status,
    this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final String status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: AppIconBadge(icon: icon, accentColor: accent, isActive: true),
      title: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: context.textSecondary,
          height: 1.4,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              status,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 4),
            Icon(AppIcons.chevronRight, color: context.textSecondary),
          ],
        ],
      ),
      onTap: onTap,
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: AppIconBadge(icon: icon, accentColor: accent, isActive: true),
      title: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: context.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
