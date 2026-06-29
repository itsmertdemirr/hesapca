import 'package:hesapca/src/app/app_theme.dart';
import 'package:hesapca/src/app/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const _primaryDestinations = [
    _Destination('/app/dashboard', Icons.dashboard_rounded, 'Panel'),
    _Destination('/app/accounts', Icons.people_alt_rounded, 'Cari'),
    _Destination('/app/transactions', Icons.swap_vert_rounded, 'Hareket'),
    _Destination('/app/reports', Icons.bar_chart_rounded, 'Rapor'),
    _Destination('/more', Icons.more_horiz_rounded, 'Daha Fazla'),
  ];

  static const _moreDestinations = [
    _Destination('/app/invoices', Icons.receipt_long_rounded, 'Faturalar'),
    _Destination('/app/inventory', Icons.inventory_2_rounded, 'Stok'),
    _Destination('/app/settings', Icons.settings_rounded, 'Ayarlar'),
  ];

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _selectedIndex(location);
    final hideNavigation = MediaQuery.viewInsetsOf(context).bottom > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 720;

        if (useRail) {
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  NavigationRail(
                    backgroundColor: AppTheme.panel,
                    selectedIndex: selectedIndex,
                    minWidth: 76,
                    labelType: NavigationRailLabelType.all,
                    onDestinationSelected: (value) =>
                        _selectDestination(context, value),
                    destinations: [
                      for (final destination in _primaryDestinations)
                        NavigationRailDestination(
                          icon: Icon(destination.icon),
                          selectedIcon: Icon(destination.icon),
                          label: Text(destination.label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: child),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          body: SafeArea(child: child),
          // Klavye geçişinde NavigationBar'ı AnimatedSwitcher ile kaldırıp
          // yeniden eklemek, hızlı viewInsets değişimlerinde Flutter'ın
          // InheritedElement bağımlılık ağacını geçersiz bırakabiliyor.
          // Offstage alt ağacı canlı tutar; yalnızca yerleşimden çıkarır.
          bottomNavigationBar: TickerMode(
            enabled: !hideNavigation,
            child: Offstage(
              key: const ValueKey('keyboard-aware-bottom-navigation'),
              offstage: hideNavigation,
              child: NavigationBar(
                key: const ValueKey('bottom-navigation'),
                selectedIndex: selectedIndex,
                onDestinationSelected: (value) =>
                    _selectDestination(context, value),
                destinations: [
                  for (final destination in _primaryDestinations)
                    NavigationDestination(
                      icon: Icon(destination.icon),
                      selectedIcon: Icon(destination.icon),
                      label: destination.label,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  int _selectedIndex(String path) {
    final directIndex = _primaryDestinations.indexWhere(
      (d) => path.startsWith(d.path),
    );
    if (directIndex >= 0) {
      return directIndex;
    }
    return _moreDestinations.any((d) => path.startsWith(d.path)) ? 4 : 0;
  }

  void _selectDestination(BuildContext context, int index) {
    final destination = _primaryDestinations[index];
    if (destination.path == '/more') {
      _showMoreSheet(context);
      return;
    }
    context.go(destination.path);
  }

  void _showMoreSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppTheme.panel,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final destination in _moreDestinations)
                ListTile(
                  minTileHeight: AppSizing.touchTarget,
                  leading: Icon(destination.icon, color: AppTheme.blue),
                  title: Text(destination.label),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.go(destination.path);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Destination {
  const _Destination(this.path, this.icon, this.label);

  final String path;
  final IconData icon;
  final String label;
}
