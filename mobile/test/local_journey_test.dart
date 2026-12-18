import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:museum_ar/app/app.dart';
import 'package:museum_ar/core/catalog_repository.dart';
import 'package:museum_ar/core/providers.dart';
import 'package:museum_ar/features/collection/detail_screen.dart';
import 'package:museum_ar/features/scanner/scanner_screen.dart';
import 'package:museum_ar/shared/models/catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Simulates denied permission, not successful barcode recognition by hardware.
class DeniedCamera extends MobileScannerPlatform {
  @override
  Stream<BarcodeCapture?> get barcodesStream => const Stream.empty();
  @override
  Stream<TorchState> get torchStateStream => const Stream.empty();
  @override
  Stream<double> get zoomScaleStateStream => const Stream.empty();
  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async =>
      throw const MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied,
      );
  @override
  Widget buildCameraView() => const SizedBox.expand();
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

// Repository I/O is covered by core tests; keep widget-event timing deterministic.
class ReadyDemoRepository extends CatalogRepository {
  ReadyDemoRepository(super.preferences, this.snapshot) : super(demo: true);
  final Catalog snapshot;
  @override
  Future<Catalog> load() async => snapshot;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final font in ['Lora', 'PlusJakartaSans']) {
      await (FontLoader(
        font,
      )..addFont(rootBundle.load('assets/fonts/$font.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  testWidgets(
    'local journey: every implemented route, denied camera, manual scan, saved data and UI capture',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final originalPlatform = MobileScannerPlatform.instance;
      MobileScannerPlatform.instance = DeniedCamera();
      addTearDown(() => MobileScannerPlatform.instance = originalPlatform);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fixtureRepository = CatalogRepository(prefs, demo: true);
      final catalog = (await tester.runAsync(fixtureRepository.load))!;
      final repository = ReadyDemoRepository(prefs, catalog);
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesProvider.overrideWithValue(prefs),
            repositoryProvider.overrideWithValue(repository),
          ],
          child: RepaintBoundary(key: boundaryKey, child: const MuseumApp()),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MuseumApp)),
      );
      final router = container.read(routerProvider);

      Future<void> capture(String name) async {
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: name);
        if (!const bool.fromEnvironment('CAPTURE_UI')) return;
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final picture = await boundary.toImage(pixelRatio: 2);
          final bytes = (await picture.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          final directory = Directory('../artifacts/ui');
          await directory.create(recursive: true);
          await File('${directory.path}/$name.png')
              .writeAsBytes(bytes.buffer.asUint8List());
          picture.dispose();
        });
      }

      await capture('01-onboarding');
      await tester.ensureVisible(find.text('Lanjut'));
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      await capture('02-onboarding-scan');
      await tester.ensureVisible(find.text('Mulai menjelajah'));
      await tester.tap(find.text('Mulai menjelajah'));
      await tester.pumpAndSettle();
      expect(prefs.getBool('onboarding.v1'), isTrue);
      await capture('03-beranda');
      await tester.tap(find.text('Jelajah'));
      await tester.pumpAndSettle();
      await capture('04-jelajah');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Tekstil'));
      await tester.pumpAndSettle();
      expect(find.text('Miniatur Jukung'), findsNothing);
      expect(find.text('Kain Sasirangan'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'tidak-ada');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Belum ada koleksi yang cocok'),
        findsOneWidget,
      );
      await capture('05-pencarian-kosong');
      await tester.enterText(find.byType(TextField), 'SASIRANGAN');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('Kain Sasirangan'), findsOneWidget);
      await capture('06-pencarian');
      router.push(
        '/collection/${catalog.items.first.id}',
        extra: catalog.items.first,
      );
      await tester.pumpAndSettle();
      await capture('07-detail');
      await tester.tap(find.byTooltip('Simpan koleksi'));
      await tester.pumpAndSettle();
      expect(
        container.read(guestProvider).favorites,
        contains(catalog.items.first.id),
      );
      router.go('/saved');
      await tester.pumpAndSettle();
      expect(find.text('Kain Sasirangan'), findsOneWidget);
      await capture('08-favorit');
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      expect(container.read(guestProvider).history, isEmpty);
      await capture('09-riwayat-kosong');

      router.push('/scan');
      await tester.pumpAndSettle();
      expect(find.textContaining('Kamera tidak tersedia'), findsOneWidget);
      await capture('10-pindai-izin-ditolak');
      Future<void> submit(String code) async {
        await tester.enterText(find.byType(TextField), code);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Buka koleksi'));
        await tester.tap(find.text('Buka koleksi'));
        await tester.pumpAndSettle();
      }

      await submit('https://example.com');
      expect(find.text('Gunakan kode berformat MUSEUM-001.'), findsOneWidget);
      expect(container.read(guestProvider).history, isEmpty);
      await submit('MUSEUM-999');
      expect(find.textContaining('Koleksi tidak ditemukan.'), findsOneWidget);
      expect(container.read(guestProvider).history, isEmpty);
      await capture('11-kode-tidak-dikenal');
      await submit(' museum-001 ');
      expect(find.text('Kain Sasirangan'), findsOneWidget);
      expect(container.read(guestProvider).history, hasLength(1));
      expect(find.byType(DetailScreen), findsOneWidget);
      expect(find.byType(ScannerScreen), findsNothing);
      router.go('/saved');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();
      await capture('12-riwayat');
      await tester.tap(find.byTooltip('Hapus'));
      await tester.pumpAndSettle();
      expect(container.read(guestProvider).history, isEmpty);
      router.go('/profile');
      await tester.pumpAndSettle();
      await capture('13-profil');
      await tester.tap(find.text('Pengaturan & bantuan'));
      await tester.pumpAndSettle();
      await capture('14-pengaturan');
      await tester.ensureVisible(find.text('Hapus cache katalog'));
      await tester.tap(find.text('Hapus cache katalog'));
      await tester.pumpAndSettle();
      expect(prefs.containsKey(repository.cacheKey), isFalse);
      // Let the cache confirmation toast finish before capturing subsequent routes.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(
        container.read(guestProvider).favorites,
        contains(catalog.items.first.id),
      );
      router.go('/saved');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Hapus koleksi tersimpan'));
      await tester.pumpAndSettle();
      expect(container.read(guestProvider).favorites, isEmpty);
      await capture('15-favorit-kosong');
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      router.go('/explore');
      await tester.pumpAndSettle();
      await capture('16-jelajah-teks-besar');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
