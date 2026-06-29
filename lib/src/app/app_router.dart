import 'package:animations/animations.dart';
import 'package:hesapca/src/app/auth_service.dart';
import 'package:hesapca/src/features/accounts/accounts_screen.dart';
import 'package:hesapca/src/features/dashboard/dashboard_screen.dart';
import 'package:hesapca/src/features/inventory/inventory_screen.dart';
import 'package:hesapca/src/features/invoices/invoices_screen.dart';
import 'package:hesapca/src/features/onboarding/gate_screen.dart';
import 'package:hesapca/src/features/onboarding/onboarding_screen.dart';
import 'package:hesapca/src/features/onboarding/unlock_screen.dart';
import 'package:hesapca/src/features/reports/reports_screen.dart';
import 'package:hesapca/src/features/settings/settings_screen.dart';
import 'package:hesapca/src/features/transactions/transactions_screen.dart';
import 'package:hesapca/src/shared/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const GateScreen()),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => _fade(state, const OnboardingScreen()),
      ),
      GoRoute(
        path: '/unlock',
        pageBuilder: (context, state) => _fade(state, const UnlockScreen()),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/app/dashboard',
            pageBuilder: (context, state) =>
                _fade(state, const DashboardScreen()),
          ),
          GoRoute(
            path: '/app/accounts',
            pageBuilder: (context, state) =>
                _fade(state, const AccountsScreen()),
          ),
          GoRoute(
            path: '/app/transactions',
            pageBuilder: (context, state) =>
                _fade(state, const TransactionsScreen()),
          ),
          GoRoute(
            path: '/app/invoices',
            pageBuilder: (context, state) =>
                _fade(state, const InvoicesScreen()),
          ),
          GoRoute(
            path: '/app/inventory',
            pageBuilder: (context, state) =>
                _fade(state, const InventoryScreen()),
          ),
          GoRoute(
            path: '/app/reports',
            pageBuilder: (context, state) =>
                _fade(state, const ReportsScreen()),
          ),
          GoRoute(
            path: '/app/settings',
            pageBuilder: (context, state) =>
                _fade(state, const SettingsScreen()),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

CustomTransitionPage<void> _fade(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeThroughTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        child: child,
      );
    },
  );
}
