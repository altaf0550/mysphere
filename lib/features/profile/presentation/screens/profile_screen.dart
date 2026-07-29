import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_constants.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/dialogs/app_dialog_manager.dart';
import 'package:mysphere/core/utils/currency_formatter.dart';
import 'package:mysphere/core/widgets/custom_card.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/goals/presentation/providers/sinking_fund_provider.dart';
import 'package:mysphere/features/lend/presentation/providers/lend_provider.dart';
import 'package:mysphere/features/profile/presentation/providers/profile_provider.dart';
import 'package:mysphere/features/profile/presentation/widgets/profile_avatar.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final user = ref.watch(currentUserProvider);
    final lends = ref.watch(lendRecordsProvider);
    final funds = ref.watch(sinkingFundsProvider);
    final portfolio = ref.watch(portfolioSummaryProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Profile',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Account, preferences, and finance tools.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.textSecondary,
                    ),
              ),
              const SizedBox(height: 24),
              CustomCard(
                radius: 24,
                onTap: () => context.push('/profile/edit'),
                child: Row(
                  children: [
                    ProfileAvatar(profile: profile, size: 72),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.isSetup
                                ? profile.displayName
                                : (user?.displayName ?? 'Set up profile'),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.email ?? profile.subtitle,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: context.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Edit profile',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: context.portfolioColor,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Icon(AppIcons.chevronRight, color: context.textSecondary),
                  ],
                ),
              ).animate().fadeIn(duration: 280.ms),
              const SizedBox(height: 24),
              _SectionTitle(title: 'Preferences'),
              CustomCard(
                radius: 24,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(AppIcons.settings, color: context.portfolioColor),
                  title: const Text('Settings'),
                  subtitle: const Text('Theme, typography & appearance'),
                  trailing: const Icon(AppIcons.chevronRight),
                  onTap: () => context.push('/settings'),
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle(title: 'Finance Tools'),
              CustomCard(
                radius: 24,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AppIcons.lend, color: context.inflowColor),
                      title: const Text('Split & Lend Tracker'),
                      subtitle: lends.maybeWhen(
                        data: (records) => Text(
                          records.isEmpty
                              ? 'Cash, EMI & card purchases'
                              : '${records.length} active records',
                        ),
                        orElse: () => const Text('Cash, EMI & card purchases'),
                      ),
                      trailing: const Icon(AppIcons.chevronRight),
                      onTap: () => context.push('/lend'),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading:
                          Icon(AppIcons.portfolio, color: context.portfolioColor),
                      title: const Text('Investment Portfolio'),
                      subtitle: portfolio.maybeWhen(
                        data: (s) => Text(
                          s.investments.isEmpty
                              ? 'Mutual funds, stocks & chit funds'
                              : CurrencyFormatter.format(s.totalValue),
                        ),
                        orElse: () =>
                            const Text('Mutual funds, stocks & chit funds'),
                      ),
                      trailing: const Icon(AppIcons.chevronRight),
                      onTap: () => context.push('/investments'),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading:
                          Icon(AppIcons.piggyBank, color: context.portfolioColor),
                      title: const Text('Sinking Funds'),
                      subtitle: funds.maybeWhen(
                        data: (items) => Text(
                          items.isEmpty
                              ? 'Create long-term reserves'
                              : '${items.length} active funds',
                        ),
                        orElse: () => const Text('Create long-term reserves'),
                      ),
                      trailing: const Icon(AppIcons.chevronRight),
                      onTap: () => context.push('/sinking-funds'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle(title: 'Account'),
              CustomCard(
                radius: 24,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AppIcons.info, color: context.inflowColor),
                      title: const Text('Firebase Project'),
                      subtitle: const Text(AppConstants.appName),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AppIcons.mail, color: context.portfolioColor),
                      title: const Text('Signed in as'),
                      subtitle: Text(user?.email ?? 'Not signed in'),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.logout,
                          color: Theme.of(context).colorScheme.error),
                      title: Text(
                        'Sign Out',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error),
                      ),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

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
