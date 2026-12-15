import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:museum_ar/core/catalog_repository.dart';
import 'package:museum_ar/core/providers.dart';
import 'package:museum_ar/shared/models/catalog.dart';
import 'package:museum_ar/app/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('scan accepts normalized IDs and rejects URL and invalid payloads', () {
    expect(normalizeScanCode(' museum-001 '), 'MUSEUM-001');
    for (final value in [
      'https://example.com',
      'MUSEUM-1',
      'MUSEUM-0001',
      'MUSEUM-001\nother',
    ]) {
      expect(normalizeScanCode(value), isNull);
    }
  });
  test(
    'demo has ten consistent labelled records and no invented media URLs',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final repo = CatalogRepository(preferences, demo: true);
      final catalog = await repo.load();
      expect(catalog.items, hasLength(10));
      for (final item in catalog.items) {
        expect(item.isDemo, isTrue);
        expect(item.thumbnail, isNull);
        expect((await repo.scan(item.code.toLowerCase()))?.id, item.id);
      }
      expect(await repo.scan('MUSEUM-999'), isNull);
    },
  );
  test(
    'offline uses its own cached catalogue; cold offline fails clearly',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final client = Dio();
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            ),
          ),
        ),
      );
      final repo = CatalogRepository(
        preferences,
        demo: false,
        apiBase: 'https://museum.test/api/v1',
        client: client,
      );
      await expectLater(repo.load(), throwsA(isA<DioException>()));
      final fixture = await rootBundle.loadString('assets/demo/catalog.json');
      await preferences.setString(repo.cacheKey, fixture);
      expect((await repo.load()).offline, isTrue);
      expect((await repo.scan('MUSEUM-001'))?.code, 'MUSEUM-001');
      final different = CatalogRepository(
        preferences,
        demo: false,
        apiBase: 'https://other.test/api/v1',
        client: client,
      );
      expect(different.cached(), isNull);
    },
  );
  test(
    'server 404 cannot resurrect an inactive collection from local cache',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final client = Dio();
      client.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.reject(
            DioException(
              requestOptions: options,
              response: Response(requestOptions: options, statusCode: 404),
              type: DioExceptionType.badResponse,
            ),
          ),
        ),
      );
      final repo = CatalogRepository(
        preferences,
        demo: false,
        apiBase: 'https://museum.test/api/v1',
        client: client,
      );
      await preferences.setString(
        repo.cacheKey,
        await rootBundle.loadString('assets/demo/catalog.json'),
      );
      expect(await repo.scan('MUSEUM-001'), isNull);
    },
  );
  test('favorites and unique visit events survive provider restart', () async {
    final prefs = await SharedPreferences.getInstance();
    var container = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(prefs)],
    );
    final store = container.read(guestProvider.notifier);
    await Future.wait([store.toggle('one'), store.toggle('two')]);
    await store.toggle('one');
    await store.recordScan('two');
    await store.recordScan('two');
    final events = container.read(guestProvider).history;
    expect(events.map((e) => e.id).toSet(), hasLength(2));
    container.dispose();
    container = ProviderContainer(
      overrides: [preferencesProvider.overrideWithValue(prefs)],
    );
    expect(container.read(guestProvider).favorites, {'two'});
    expect(container.read(guestProvider).history, hasLength(2));
    await container.read(guestProvider.notifier).removeVisit(events.first.id);
    expect(container.read(guestProvider).history, hasLength(1));
    container.dispose();
  });
  test('branding accepts demo palette but rejects malformed and low contrast config', () async {
    final fixture = jsonDecode(
      await rootBundle.loadString('assets/demo/catalog.json'),
    );
    final colors = Map<String, dynamic>.from(fixture['museum']['theme_config']);
    expect(validatedPalette(colors), isNotNull);
    expect(validatedPalette({...colors, 'textPrimary': '#FFFFFF'}), isNull);
    expect(
      validatedPalette({...colors, 'primary': 'javascript:alert(1)'}),
      isNull,
    );
    expect(validatedPalette({}), isNull);
  });
}
