import 'package:hesapca/src/app/app_theme.dart';
import 'package:hesapca/src/data/app_database.dart';
import 'package:hesapca/src/data/providers.dart';
import 'package:hesapca/src/features/accounts/accounts_screen.dart';
import 'package:hesapca/src/features/dashboard/dashboard_screen.dart';
import 'package:hesapca/src/features/reports/reports_screen.dart';
import 'package:hesapca/src/features/settings/settings_screen.dart';
import 'package:hesapca/src/shared/app_shell.dart';
import 'package:hesapca/src/shared/forms.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('dashboard chart renders empty state accessibly', (tester) async {
    await _pumpScreen(tester, const DashboardScreen());

    expect(find.text('Hesapça'), findsOneWidget);
    expect(find.text('Grafik için veri yok'), findsOneWidget);
    expect(find.text('Henüz hareket yok'), findsOneWidget);
  });

  for (final width in [320.0, 360.0, 390.0, 412.0, 430.0, 600.0]) {
    for (final scale in [1.0, 1.3, 1.5, 2.0]) {
      testWidgets(
        'reports has no overflow at ${width.toInt()}dp scale $scale',
        (tester) async {
          await _pumpScreen(
            tester,
            const ReportsScreen(),
            width: width,
            height: 900,
            textScale: scale,
          );

          expect(find.text('Raporlar'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'settings shows app and GitHub-only developer information',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await _pumpScreen(tester, const SettingsScreen());

      await tester.scrollUntilVisible(
        find.text('Uygulama ve geliştirici'),
        300,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('Hesapça v0.2.7'), findsOneWidget);
      expect(find.text('Mert Demir'), findsOneWidget);
      expect(find.text('@itsmertdemirr'), findsOneWidget);
      expect(find.textContaining('gmail'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'keyboard inset transitions preserve bottom navigation dependencies',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final bottomInset = ValueNotifier<double>(0);
      addTearDown(bottomInset.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountsProvider.overrideWith((ref) => Stream.value(<Account>[])),
            transactionsProvider.overrideWith(
              (ref) => Stream.value(<LedgerTransaction>[]),
            ),
            productsProvider.overrideWith((ref) => Stream.value(<Product>[])),
            invoicesProvider.overrideWith((ref) => Stream.value(<Invoice>[])),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: ValueListenableBuilder<double>(
              valueListenable: bottomInset,
              builder: (context, inset, child) => MediaQuery(
                data: MediaQueryData(
                  size: const Size(390, 844),
                  viewInsets: EdgeInsets.only(bottom: inset),
                ),
                child: child!,
              ),
              child: const AppShell(
                location: '/app/accounts',
                child: AccountsScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byType(NavigationBar, skipOffstage: false),
        findsOneWidget,
      );

      bottomInset.value = 320;
      await tester.pump();
      expect(
        find.byType(NavigationBar, skipOffstage: false),
        findsOneWidget,
      );

      final offstage = tester.widget<Offstage>(
        find.byKey(
          const ValueKey('keyboard-aware-bottom-navigation'),
          skipOffstage: false,
        ),
      );
      expect(offstage.offstage, isTrue);

      bottomInset.value = 0;
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationBar), findsOneWidget);
    },
  );

  testWidgets(
    'form dialog waits for reverse transition before controller disposal',
    (tester) async {
      late TextEditingController controller;
      Future<void>? dialogOperation;
      var operationCompleted = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () {
                    controller = TextEditingController();
                    dialogOperation = showAppFormDialog<void>(
                      context: context,
                      title: 'Test formu',
                      barrierDismissible: false,
                      child: AppTextFormField(
                        controller: controller,
                        label: 'Ünvan',
                      ),
                    ).whenComplete(() {
                      controller.dispose();
                      operationCompleted = true;
                    });
                  },
                  child: const Text('Formu aç'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Formu aç'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, 'Ünvan'), findsOneWidget);

      Navigator.of(tester.element(find.byType(Dialog))).pop();
      await tester.pump();

      expect(operationCompleted, isFalse);
      expect(tester.takeException(), isNull);

      await tester.pumpAndSettle();
      await dialogOperation!;

      expect(operationCompleted, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PIN dialog accepts first character without framework assertion',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await _pumpScreen(tester, const SettingsScreen());

      await tester.tap(find.text('Yenile'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Yeni PIN *'),
        '1',
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      final editable = tester.widget<EditableText>(
        find.byType(EditableText).first,
      );
      expect(editable.obscureText, isTrue);
    },
  );
}

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child, {
  double width = 390,
  double height = 844,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        accountsProvider.overrideWith((ref) => Stream.value(<Account>[])),
        transactionsProvider.overrideWith(
          (ref) => Stream.value(<LedgerTransaction>[]),
        ),
        productsProvider.overrideWith((ref) => Stream.value(<Product>[])),
        invoicesProvider.overrideWith((ref) => Stream.value(<Invoice>[])),
      ],
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, height),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(body: SafeArea(child: child)),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 250));
}
