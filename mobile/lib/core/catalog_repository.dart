import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shared/models/catalog.dart';

class CatalogRepository {
  CatalogRepository(
    this.preferences, {
    Dio? client,
    this.demo = const bool.fromEnvironment('DEMO_MODE'),
    this.apiBase = const String.fromEnvironment('API_BASE_URL'),
  }) : client =
           client ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 8),
               receiveTimeout: const Duration(seconds: 8),
             ),
           );
  final SharedPreferences preferences;
  final Dio client;
  final bool demo;
  final String apiBase;
  String get cacheKey => 'catalog.v1.${demo ? 'demo' : apiBase}';
  Catalog? cached() {
    try {
      final raw = preferences.getString(cacheKey);
      return raw == null
          ? null
          : Catalog.fromJson(jsonDecode(raw), offline: true);
    } catch (_) {
      return null;
    }
  }

  Future<Catalog> load() async {
    try {
      final Catalog catalog;
      if (demo) {
        catalog = Catalog.fromJson(
          jsonDecode(await rootBundle.loadString('assets/demo/catalog.json')),
        );
      } else {
        final uri = Uri.tryParse(apiBase);
        if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
          throw StateError('API_BASE_URL must use HTTPS');
        }
        final base = apiBase.replaceFirst(RegExp(r'/$'), '');
        final results = await Future.wait([
          client.get('$base/collections'),
          client.get('$base/museum'),
        ]);
        catalog = Catalog.fromJson({
          'collections': results[0].data['data'],
          'museum': results[1].data['data'],
        });
      }
      await preferences.setString(cacheKey, jsonEncode(catalog.toJson()));
      return catalog;
    } catch (_) {
      final previous = cached();
      if (previous != null) return previous;
      rethrow;
    }
  }

  Future<Collection?> scan(String raw) async {
    final code = normalizeScanCode(raw);
    if (code == null) throw const FormatException('INVALID_CODE');
    if (demo) {
      return (await load()).items.where((c) => c.code == code).firstOrNull;
    }
    try {
      final uri = Uri.tryParse(apiBase);
      if (uri?.scheme != 'https') throw StateError('Invalid API configuration');
      final response = await client.get(
        '${apiBase.replaceFirst(RegExp(r'/$'), '')}/scan/$code',
      );
      return Collection(Map<String, dynamic>.from(response.data['data']));
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      if (error.response != null) rethrow;
      final items = cached()?.items.where((c) => c.code == code);
      if (items != null && items.isNotEmpty) return items.first;
      rethrow;
    }
  }
}
