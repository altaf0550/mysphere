import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/core/constants/app_icons.dart';
import 'package:mysphere/core/widgets/glass_container.dart';
import 'package:mysphere/features/analytics/presentation/screens/analytics_screen.dart';
import 'package:mysphere/features/home/presentation/screens/home_screen.dart';
import 'package:mysphere/features/investments/presentation/screens/investments_screen.dart';
import 'package:mysphere/features/lend/presentation/screens/lend_borrow_screen.dart';
import 'package:mysphere/features/settings/presentation/screens/settings_screen.dart';
import 'package:mysphere/features/transactions/presentation/screens/add_transaction_screen.dart';
import 'package:mysphere/features/transactions/presentation/screens/transactions_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorHomeKey = GlobalKey<NavigatorState>(debugLabel: 'home');
final _shellNavigatorTransactionsKey =
    GlobalKey<NavigatorState>(debugLabel: 'transactions');
final _shellNavigatorAnalyticsKey =
    GlobalKey<NavigatorState>(debugLabel: 'analytics');
final _shellNavigatorSettingsKey =
    GlobalKey<NavigatorState>(debugLabel: 'settings');

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    routes: [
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
            navigatorKey: _shellNavigatorSettingsKey,
            routes: [
              GoRoute(
                path: '/settings',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: SettingsScreen(),
                ),
              ),
            ],
          ),
        ],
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
    ],
  );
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showFabMenu(context),
        child: const Icon(AppIcons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: GlassContainer(
        radius: 0,
        padding: EdgeInsets.zero,
        opacity: 0.92,
        child: BottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          onTap: navigationShell.goBranch,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(AppIcons.dashboard),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(AppIcons.transactions),
              label: 'Transactions',
            ),
            BottomNavigationBarItem(
              icon: Icon(AppIcons.analytics),
              label: 'Analytics',
            ),
            BottomNavigationBarItem(
              icon: Icon(AppIcons.settings),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }

  void _showFabMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(ctx).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(AppIcons.transactions, color: Theme.of(ctx).colorScheme.primary),
              title: const Text('Add Transaction'),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/transactions/add');
              },
            ),
            ListTile(
              leading: const Icon(AppIcons.lend),
              title: const Text('Split & Lend'),
              subtitle: const Text('Cash, EMI or card purchase'),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/lend');
              },
            ),
            ListTile(
              leading: const Icon(AppIcons.portfolio),
              title: const Text('Add Investment'),
              subtitle: const Text('Mutual fund, stock or chit fund'),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/investments');
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
