import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/core/widgets/app_bottom_nav_bar.dart';
import 'package:mysphere/features/analytics/presentation/screens/analytics_screen.dart';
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
import 'package:mysphere/features/settings/presentation/screens/settings_screen.dart';
import 'package:mysphere/features/settings/presentation/screens/faq_screen.dart';
import 'package:mysphere/features/reports/presentation/screens/month_statement_screen.dart';
import 'package:mysphere/features/reports/presentation/screens/reports_screen.dart';
import 'package:mysphere/features/audit/presentation/screens/month_audit_screen.dart';
import 'package:mysphere/features/transactions/domain/entities/transaction.dart';
import 'package:mysphere/features/transactions/presentation/screens/add_transaction_screen.dart';
import 'package:mysphere/features/transactions/presentation/screens/transactions_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorHomeKey = GlobalKey<NavigatorState>(debugLabel: 'home');
final _shellNavigatorTransactionsKey =
    GlobalKey<NavigatorState>(debugLabel: 'transactions');
final _shellNavigatorAnalyticsKey =
    GlobalKey<NavigatorState>(debugLabel: 'analytics');
final _shellNavigatorProfileKey =
    GlobalKey<NavigatorState>(debugLabel: 'profile');

bool _isAuthCallback(Uri uri) {
  final blob = '${uri.scheme}|${uri.host}|${uri.path}|${uri.query}'.toLowerCase();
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
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: HomeScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorTransactionsKey,
            routes: [
              GoRoute(
                path: '/transactions',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: TransactionsScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorAnalyticsKey,
            routes: [
              GoRoute(
                path: '/analytics',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: AnalyticsScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorProfileKey,
            routes: [
              GoRoute(
                path: '/profile',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: ProfileScreen(),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/profile/edit',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const EditProfileScreen(),
          transitionsBuilder: (context, animation, secondary, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const SettingsScreen(),
          transitionsBuilder: (context, animation, secondary, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/reports',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const ReportsScreen(),
          transitionsBuilder: (context, animation, secondary, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
        routes: [
          GoRoute(
            path: 'statement',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) => CustomTransitionPage(
              child: const MonthStatementScreen(),
              transitionsBuilder: (context, animation, secondary, child) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  )),
                  child: child,
                );
              },
            ),
          ),
          GoRoute(
            path: 'audit',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) => CustomTransitionPage(
              child: const MonthAuditScreen(),
              transitionsBuilder: (context, animation, secondary, child) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  )),
                  child: child,
                );
              },
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/faq',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const FaqScreen(),
          transitionsBuilder: (context, animation, secondary, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/transactions/add',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final type = state.uri.queryParameters['type'];
          return CustomTransitionPage(
            child: AddTransactionScreen(
              initialType: type == 'income'
                  ? TransactionTypeRoute.income
                  : TransactionTypeRoute.expense,
            ),
            transitionsBuilder: (context, animation, secondary, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                )),
                child: child,
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/transactions/edit',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) {
          final existing = state.extra;
          return CustomTransitionPage(
            child: AddTransactionScreen(
              existing: existing is Transaction ? existing : null,
            ),
            transitionsBuilder: (context, animation, secondary, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                )),
                child: child,
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/lend',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const LendBorrowScreen(),
          transitionsBuilder: (context, animation, secondary, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
        routes: [
          GoRoute(
            path: 'emi/:uuid',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) {
              final uuid = state.pathParameters['uuid']!;
              return CustomTransitionPage(
                child: EmiScheduleScreen(recordUuid: uuid),
                transitionsBuilder: (context, animation, secondary, child) {
                  return SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(1, 0),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    )),
                    child: child,
                  );
                },
              );
            },
          ),
          GoRoute(
            path: 'finance/:uuid',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) {
              final uuid = state.pathParameters['uuid']!;
              return CustomTransitionPage(
                child: FinanceScheduleScreen(recordUuid: uuid),
                transitionsBuilder: (context, animation, secondary, child) {
                  return SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(1, 0),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    )),
                    child: child,
                  );
                },
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/investments',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const InvestmentsScreen(),
          transitionsBuilder: (context, animation, secondary, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/credit-cards',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const CreditCardsScreen(),
          transitionsBuilder: (context, animation, secondary, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
        routes: [
          GoRoute(
            path: ':cardId',
            parentNavigatorKey: _rootNavigatorKey,
            pageBuilder: (context, state) {
              final cardId = state.pathParameters['cardId']!;
              return CustomTransitionPage(
                child: CreditCardDetailScreen(cardId: cardId),
                transitionsBuilder: (context, animation, secondary, child) {
                  return SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(1, 0),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    )),
                    child: child,
                  );
                },
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/budgets',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const BudgetsScreen(),
          transitionsBuilder: (context, animation, secondary, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
      ),
      GoRoute(
        path: '/sinking-funds',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => CustomTransitionPage(
          child: const SinkingFundsScreen(),
          transitionsBuilder: (context, animation, secondary, child) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              )),
              child: child,
            );
          },
        ),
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
    return Scaffold(
      body: navigationShell,
      extendBody: true,
      floatingActionButton: AppAddButton(
        onPressed: () => QuickActionSheet.show(context),
      ),
      floatingActionButtonLocation: const FabAboveBottomNavLocation(),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: AppBottomNavBar(
          currentIndex: navigationShell.currentIndex,
          onDestinationSelected: navigationShell.goBranch,
        ),
      ),
    );
  }
}
