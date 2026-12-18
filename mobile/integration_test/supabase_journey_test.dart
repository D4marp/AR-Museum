import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:museum_ar/main.dart' as app;
import 'package:museum_ar/app/app.dart';
import 'package:museum_ar/core/auth.dart';
import 'package:museum_ar/core/providers.dart';
import 'package:museum_ar/features/collection/detail_screen.dart';
import 'package:museum_ar/features/auth/login_screen.dart';
import 'package:museum_ar/shared/widgets/catalog_widgets.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Android: live catalogue, real demo login, cloud favorite, local logout',
    (tester) async {
      expect(
        authAvailable,
        isTrue,
        reason: 'Pass the public Supabase build config',
      );
      expect(const bool.fromEnvironment('DEMO_MODE'), isFalse);
      // Use the native Android preferences plugin with an isolated QA prefix.
      // Existing application preferences and visitor data are never cleared.
      SharedPreferences.setPrefix(
        'museum_qa_${DateTime.now().millisecondsSinceEpoch}.',
      );
      await app.main();
      Future<void> until(
        bool Function() ready,
        String label, {
        Duration timeout = const Duration(seconds: 45),
      }) async {
        final end = DateTime.now().add(timeout);
        while (!ready() && DateTime.now().isBefore(end)) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(ready(), isTrue, reason: label);
        debugPrint('QA passed: $label');
      }

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> tab(String label) async {
        await tap(
          find.byWidgetPredicate(
            (widget) =>
                widget is NavigationDestination && widget.label == label,
          ),
        );
        final index = [
          'Beranda',
          'Jelajah',
          'Pindai',
          'Koleksi',
          'Profil',
        ].indexOf(label);
        await until(
          () =>
              tester
                  .widget<NavigationBar>(find.byType(NavigationBar))
                  .selectedIndex ==
              index,
          'Navigation destination: $label',
        );
      }

      await until(
        () =>
            find.text('Lewati').evaluate().isNotEmpty ||
            find.byType(NavigationBar).evaluate().isNotEmpty,
        'Startup',
      );
      if (find.text('Lewati').evaluate().isNotEmpty) {
        await tap(find.text('Lewati'));
      }
      await until(
        () => find.byType(NavigationBar).evaluate().isNotEmpty,
        'Guest navigation',
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MuseumApp)),
      );
      await until(
        () => container.read(catalogProvider).hasValue,
        'Catalogue from live API',
      );
      final catalogue = container.read(catalogProvider).requireValue;
      expect(catalogue.items, hasLength(10));
      expect(catalogue.offline, isFalse);
      await tab('Profil');
      expect(
        container.read(routerProvider).routeInformationProvider.value.uri.path,
        '/profile',
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile-sign-in')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await until(
        () => find.byKey(const Key('profile-sign-in')).evaluate().isNotEmpty,
        'Guest sign-in action',
      );
      await tap(find.byKey(const Key('profile-sign-in')));
      await until(
        () => find.byType(LoginScreen).evaluate().isNotEmpty,
        'Login screen',
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('login-demo')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(find.byKey(const Key('login-demo')));
      await tap(find.byKey(const Key('login-submit')));
      await until(
        () => find.byKey(const Key('profile-sign-out')).evaluate().isNotEmpty,
        'Real Supabase login and account data',
      );
      final session = container.read(authProvider)!;
      expect(session.email, 'demo@museum-ar.test');
      final api = container.read(supabaseProvider);
      addTearDown(() => api.signOut(session));
      final original = (await api.select(
        session,
        'favorites',
        'select=collection_id',
      )).map((row) => row['collection_id'] as String).toSet();
      final candidates = catalogue.items.where(
        (item) => !original.contains(item.id),
      );
      final item = candidates.firstOrNull ?? catalogue.items.first;
      final added = !original.contains(item.id);
      Future<bool> cloudContains() async => (await api.select(
        session,
        'favorites',
        'select=collection_id',
      )).any((row) => row['collection_id'] == item.id);
      Future<void> waitForCloud(bool expected) async {
        for (var attempt = 0; attempt < 15; attempt++) {
          if (await cloudContains() == expected) {
            debugPrint('QA passed: Cloud favorite present = $expected');
            return;
          }
          await tester.pump(const Duration(seconds: 1));
        }
        fail('Favorite did not reach expected cloud state');
      }

      try {
        await tab('Jelajah');
        await until(
          () => find.byType(TextField).evaluate().isNotEmpty,
          'Explore search',
        );
        await tester.enterText(find.byType(TextField), item.name);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 500));
        final card = find.byWidgetPredicate(
          (widget) => widget is CollectionCard && widget.item.id == item.id,
        );
        await tester.scrollUntilVisible(
          card,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tap(find.descendant(of: card, matching: find.byType(InkWell)));
        await until(
          () => find.byType(DetailScreen).evaluate().isNotEmpty,
          'Collection detail',
        );
        if (added) await tap(find.byTooltip('Simpan koleksi'));
        await waitForCloud(true);
        expect(find.byTooltip('Hapus koleksi tersimpan'), findsOneWidget);
        if (added) {
          await tap(find.byTooltip('Hapus koleksi tersimpan'));
          await waitForCloud(false);
        }
        await tap(find.byType(BackButton));
        await tester.pump(const Duration(milliseconds: 400));
        await tab('Profil');
        await tap(find.byKey(const Key('profile-sign-out')));
        await until(
          () => container.read(authProvider) == null,
          'Logout clears the local auth session',
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('profile-sign-in')),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const Key('profile-sign-in')), findsOneWidget);
      } finally {
        // Only remove a favorite created by this QA run; never change existing rows.
        if (added &&
            container.read(authProvider) != null &&
            await cloudContains()) {
          await api.delete(session, 'favorites', 'collection_id=eq.${item.id}');
        }
        if (container.read(authProvider) != null) {
          await container.read(authProvider.notifier).signOut();
        }
      }
    },
  );
}
