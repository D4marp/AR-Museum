import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shared/models/catalog.dart';
import 'catalog_repository.dart';

final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Initialize preferences at bootstrap'),
);
final repositoryProvider = Provider(
  (ref) => CatalogRepository(ref.watch(preferencesProvider)),
);

class CatalogController extends AsyncNotifier<Catalog> {
  @override
  Future<Catalog> build() async {
    final repository = ref.watch(repositoryProvider);
    final cached = repository.cached();
    if (cached != null) {
      // Render the local catalogue immediately; refresh without holding up Home.
      Future<void>(() async {
        try {
          final fresh = await repository.load();
          if (ref.mounted) state = AsyncData(fresh);
        } catch (_) {
          // A cache clear during an offline refresh must not hide the visible snapshot.
        }
      });
      return cached;
    }
    return repository.load();
  }
}

final catalogProvider = AsyncNotifierProvider<CatalogController, Catalog>(
  CatalogController.new,
);

class Visit {
  Visit({
    required this.id,
    required this.collectionId,
    required this.visitedAt,
  });
  final String id, collectionId, visitedAt;
  Map<String, dynamic> toJson() => {
    'event_id': id,
    'collection_id': collectionId,
    'visited_at': visitedAt,
  };
  factory Visit.fromJson(Map<String, dynamic> json) => Visit(
    id: json['event_id'],
    collectionId: json['collection_id'],
    visitedAt: json['visited_at'],
  );
}

class GuestData {
  GuestData({required this.favorites, required this.history});
  final Set<String> favorites;
  final List<Visit> history;
}

String _uuid() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class GuestStore extends Notifier<GuestData> {
  Future<void> _pending = Future.value();
  Future<void> _mutate(GuestData Function(GuestData) change) {
    final operation = _pending.then((_) => _save(change(state)));
    _pending = operation.catchError((Object _) {});
    return operation;
  }

  String get _key =>
      'guest.v1.${const bool.fromEnvironment('DEMO_MODE') ? 'demo' : const String.fromEnvironment('API_BASE_URL')}';
  @override
  GuestData build() {
    try {
      final raw = ref.read(preferencesProvider).getString(_key);
      if (raw != null) {
        final json = jsonDecode(raw);
        return GuestData(
          favorites: Set<String>.from(json['favorites']),
          history: (json['history'] as List)
              .map((e) => Visit.fromJson(e))
              .toList(),
        );
      }
    } catch (_) {
      /* Corrupt guest data does not block catalogue access. */
    }
    return GuestData(favorites: {}, history: []);
  }

  Future<void> _save(GuestData next) async {
    final saved = await ref
        .read(preferencesProvider)
        .setString(
          _key,
          jsonEncode({
            'favorites': next.favorites.toList(),
            'history': next.history.map((v) => v.toJson()).toList(),
          }),
        );
    if (!saved) throw StateError('Local save failed');
    state = next;
  }

  Future<void> toggle(String id) => _mutate((current) {
    final favorites = {...current.favorites};
    if (!favorites.add(id)) favorites.remove(id);
    return GuestData(favorites: favorites, history: current.history);
  });

  Future<void> recordScan(String id) => _mutate(
    (current) => GuestData(
      favorites: current.favorites,
      history: [
        Visit(
          id: _uuid(),
          collectionId: id,
          visitedAt: DateTime.now().toUtc().toIso8601String(),
        ),
        ...current.history,
      ],
    ),
  );
  Future<void> removeVisit(String eventId) => _mutate(
    (current) => GuestData(
      favorites: current.favorites,
      history: current.history.where((e) => e.id != eventId).toList(),
    ),
  );
}

final guestProvider = NotifierProvider<GuestStore, GuestData>(GuestStore.new);
