import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:museum_ar/app/app.dart';
import 'package:museum_ar/core/catalog_repository.dart';
import 'package:museum_ar/core/providers.dart';

void main() {
  testWidgets(
    'guest onboarding, catalogue detail and favorite work without login',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = CatalogRepository(prefs, demo: true);
      await tester.runAsync(repository.load);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesProvider.overrideWithValue(prefs),
            repositoryProvider.overrideWithValue(repository),
          ],
          child: const MuseumApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dekat dengan cerita leluhur'), findsOneWidget);
      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();
      expect(find.text('Warisan yang hidup'), findsOneWidget);
      await tester.tap(find.text('Jelajah'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'sasirangan');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('Kain Sasirangan'), findsOneWidget);
      await tester.ensureVisible(find.text('Kain Sasirangan'));
      await tester.tap(find.text('Kain Sasirangan'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Simpan koleksi'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hapus koleksi tersimpan'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      // Returning from detail must not reopen the search keyboard.
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'explore handles large text and narrow portrait without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'onboarding.v1': true});
      final prefs = await SharedPreferences.getInstance();
      final repository = CatalogRepository(prefs, demo: true);
      await tester.runAsync(repository.load);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesProvider.overrideWithValue(prefs),
            repositoryProvider.overrideWithValue(repository),
          ],
          child: Builder(builder: (context) => const MuseumApp()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jelajah'));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(TextField));
      expect(MediaQuery.sizeOf(context).width, 390);
      expect(MediaQuery.textScalerOf(context).scale(16), 32);
      expect(tester.takeException(), isNull);
    },
  );
}
