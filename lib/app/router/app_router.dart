import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/router/app_page_transitions.dart';
import 'package:mysphere/app/theme/app_spacing.dart';
import 'package:mysphere/core/widgets/app_bottom_nav_bar.dart';
import 'package:mysphere/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:mysphere/features/coming_up/presentation/screens/coming_up_screen.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';
import 'package:mysphere/features/auth/presentation/screens/login_screen.dart';
import 'package:mysphere/features/auth/presentation/screens/onboarding_screen.dart';
import 'package:mysphere/features/home/presentation/screens/home_screen.dart';
import 'package:mysphere/features/investments/presentation/screens/investments_screen.dart';
import 'package:mysphere/features/lend/presentation/screens/emi_schedule_screen.dart';
import 'package:mysphere/features/lend/presentation/screens/finance_schedule_screen.dart';
import 'package:mysphere/features/lend/presentation/screens/lend_borrow_screen.dart';
import 'package:mysphere/features/budgets/presentation/screens/budgets_screen.dart';
import 'package:mysphere/features/credit_cards/presentation/screens/credit_card_detail_screen.dart';
import 'package:mysphere/features/credit_cards/presentation/screens/credit_cards_screen.dart';
import 'package:mysphere/features/goals/presentation/screens/sinking_funds_screen.dart';
import 'package:mysphere/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:mysphere/features/profile/presentation/screens/profile_screen.dart';
import 'package:mysphere/features/recurring/presentation/screens/monthly_preview_screen.dart';
import 'package:mysphere/features/recurring/presentation/screens/recurring_settings_screen.dart';
import 'package:mysphere/features/settings/presentation/screens/feature_modules_screen.dart';
import 'package:mysphere/features/settings/presentation/screens/language_settings_screen.dart';
import 'package:mysphere/features/settings/presentation/screens/settings_screen.dart';
import 'package:mysphere/features/settings/presentation/screens/faq_screen.dart';
import 'package:mysphere/features/reports/presentation/screens/month_statement_screen.dart';
import 'package:mysphere/features/reports/presentation/screens/reports_screen.dart';
import 'package:mysphere/features/audit/presentation/screens/month_audit_screen.dart';
import 'package:mysphere/features/tools/presentation/screens/interest_calculator_screen.dart';
import 'package:mysphere/features/tools/presentation/screens/tools_screen.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:mysphere/features/transactions/presentation/screens/add_transaction_screen.dart';
import 'package:mysphere/features/transactions/presentation/screens/transactions_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorHomeKey = GlobalKey<NavigatorState>(debugLabel: 'home');
final _shellNavigatorTransactionsKey = GlobalKey<NavigatorState>(
  debugLabel: 'transactions',
);
final _shellNavigatorAnalyticsKey = GlobalKey<NavigatorState>(
  debugLabel: 'analytics',
);
final _shellNavigatorProfileKey = GlobalKey<NavigatorState>(
  debugLabel: 'profile',
);

bool _isAuthCallback(Uri uri) {
  final blob = '${uri.scheme}|${uri.host}|${uri.path}|${uri.query}'
      .toLowerCase();
  return blob.contains('firebaseauth') ||
      blob.contains('/__/auth') ||
      blob.contains('recaptcha') ||
      uri.path.toLowerCase().contains('firebaseauth');
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    onException: (context, state, router) {
      // Firebase phone-auth reCAPTCHA returns via a custom URL. That is not an
      // app route — keep the current screen (and open sheets) instead of
      // GoRouter's "Page not found".
      if (_isAuthCallback(state.uri)) return;
      final signedIn = FirebaseAuth.instance.currentUser != null;
      router.go(signedIn ? '/home' : '/login');
    },
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == '/login';
      final authAsync = ref.read(authStateProvider);
      final user = authAsync.asData?.value;
      final loading = authAsync.isLoading;

      if (loading) return null;
      final onboarding = state.matchedLocation == '/onboarding';
      final needsOnboard = ref.read(needsOnboardingProvider);

      if (user == null && !loggingIn) return '/login';
      if (user != null && loggingIn && !needsOnboard) return '/home';
      if (user != null && needsOnboard && !onboarding) return '/onboarding';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavigatorHomeKey,
            routes: [
              GoRoute(
                path: '/home',
                pageBuilder: (context, state) =>
                    appTabPage(child: const HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorTransactionsKey,
            routes: [
              GoRoute(
                path: '/transactions',
                pageBuilder: (context, state) =>
                    appTabPage(child: const TransactionsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorAnalyticsKey,
            routes: [
              GoRoute(
                path: '/analytics',
                pageBuilder: (context, state) =>
                    appTabPage(child: const AnalyticsScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorProfileKey,
            routes: [
              GoRoute(
                path: '/profile',
                pageBuilder: (context, state) =>
                    appTabPage(child: const ProfileScreen()),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/coming-up',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const ComingUpScreen()),
      ),
      GoRoute(
        path: '/profile/edit',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const EditProfileScreen()),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const SettingsScreen()),
        routes: [
          GoRoute(
            path: 'features',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) =>
                appPushPage(child: const FeatureModulesScreen()),
          ),
          GoRoute(
            path: 'language',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) =>
                appPushPage(child: const LanguageSettingsScreen()),
          ),
          GoRoute(
            path: 'recurring',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) =>
                appPushPage(child: const RecurringSettingsScreen()),
          ),
        ],
      ),
      GoRoute(
        path: '/monthly-preview',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const MonthlyPreviewScreen()),
      ),
      GoRoute(
        path: '/reports',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const ReportsScreen()),
        routes: [
          GoRoute(
            path: 'statement',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) =>
                appPushPage(child: const MonthStatementScreen()),
          ),
          GoRoute(
            path: 'audit',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) =>
                appPushPage(child: const MonthAuditScreen()),
          ),
        ],
      ),
      GoRoute(
        path: '/faq',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => appPushPage(child: const FaqScreen()),
      ),
      GoRoute(
        path: '/transactions/add',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final type = state.uri.queryParameters['type'];
          return appModalPage(
            child: AddTransactionScreen(
              initialType: type == 'income'
                  ? TransactionTypeRoute.income
                  : TransactionTypeRoute.expense,
            ),
          );
        },
      ),
      GoRoute(
        path: '/transactions/edit',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final existing = state.extra;
          return appModalPage(
            child: AddTransactionScreen(
              existing: existing is Transaction ? existing : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/lend',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const LendBorrowScreen()),
        routes: [
          GoRoute(
            path: 'emi/:uuid',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) {
              final uuid = state.pathParameters['uuid']!;
              return appPushPage(child: EmiScheduleScreen(recordUuid: uuid));
            },
          ),
          GoRoute(
            path: 'finance/:uuid',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) {
              final uuid = state.pathParameters['uuid']!;
              return appPushPage(
                child: FinanceScheduleScreen(recordUuid: uuid),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/investments',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const InvestmentsScreen()),
      ),
      GoRoute(
        path: '/credit-cards',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const CreditCardsScreen()),
        routes: [
          GoRoute(
            path: ':cardId',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) {
              final cardId = state.pathParameters['cardId']!;
              return appPushPage(child: CreditCardDetailScreen(cardId: cardId));
            },
          ),
        ],
      ),
      GoRoute(
        path: '/budgets',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const BudgetsScreen()),
      ),
      GoRoute(
        path: '/sinking-funds',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const SinkingFundsScreen()),
      ),
      GoRoute(
        path: '/tools',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) =>
            appPushPage(child: const ToolsScreen()),
        routes: [
          GoRoute(
            path: 'interest',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) =>
                appPushPage(child: const InterestCalculatorScreen()),
          ),
        ],
      ),
    ],
  );

  ref.listen<AsyncValue<User?>>(authStateProvider, (_, _) {
    router.refresh();
  });
  ref.listen<bool>(needsOnboardingProvider, (_, _) {
    router.refresh();
  });

  ref.onDispose(router.dispose);
  return router;
});

enum TransactionTypeRoute { income, expense }

class _AppShell extends StatelessWidget {
  const _AppShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    // Keep FAB + nav in the same Stack so they share one inset calculation.
    // Scaffold.floatingActionButton can undershoot when minInsets.bottom is 0.
    final fabBottom = AppSize.fabBottomOffset(
      MediaQuery.viewPaddingOf(context).bottom,
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          navigationShell,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AppBottomNavBar(
              currentIndex: navigationShell.currentIndex,
              onDestinationSelected: navigationShell.goBranch,
            ),
          ),
          Positioned(
            right: AppSize.bottomNavInset,
            bottom: fabBottom,
            child: AppAddButton(
              onPressed: () => QuickActionSheet.show(context),
            ),
          ),
        ],
      ),
    );
  }
}
