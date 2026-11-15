import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_ledger/app/app.dart';
import 'package:home_ledger/app/config/app_config.dart';
import 'package:material_ui/material_ui.dart';

Widget app({Locale? locale, ThemeMode? mode}) => ProviderScope(
  overrides: [
    appConfigProvider.overrideWithValue(
      const AppConfig(flavor: AppFlavor.dev, apiBaseUrl: 'http://localhost:3000'),
    ),
  ],
  child: HomeLedgerApp(locale: locale),
);

void main() {
  testWidgets('shows the empty Home in English, left to right', (tester) async {
    await tester.pumpWidget(app(locale: const Locale('en')));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('No entries yet'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('No entries yet')));
    expect(dir, TextDirection.ltr);
  });

  testWidgets('shows the empty Home in Urdu, right to left', (tester) async {
    await tester.pumpWidget(app(locale: const Locale('ur')));
    await tester.pumpAndSettle();

    expect(find.text('ابھی کوئی اندراج نہیں'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('ابھی کوئی اندراج نہیں')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('works with large text (200%) without overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(app(locale: const Locale('en')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses the dark palette when the system is dark', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(app(locale: const Locale('en')));
    await tester.pumpAndSettle();
    final theme = Theme.of(tester.element(find.text('Home')));
    expect(theme.brightness, Brightness.dark);
  });

  testWidgets('meets tap-target and labelling guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app(locale: const Locale('en')));
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
