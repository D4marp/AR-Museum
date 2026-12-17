import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shared/models/catalog.dart';
import 'auth.dart';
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

  static const _base = bool.fromEnvironment('DEMO_MODE')
      ? 'demo'
      : String.fromEnvironment('API_BASE_URL');
  String? _userId;
  String get _key =>
      _userId == null ? 'guest.v1.$_base' : 'user.v1.$_userId.$_base';
  @override
  GuestData build() {
    _userId = ref.watch(authProvider.select((s) => s?.userId));
    return _read(_key);
  }

  GuestData _read(String key) {
    try {
      final raw = ref.read(preferencesProvider).getString(key);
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

  /// Mirrors a change to the signed-in account. Local data is already saved,
  /// so a failed or offline request never blocks the visitor.
  Future<void> _remote(
    Future<void> Function(AuthSession, SupabaseClientLite) op,
  ) async {
    try {
      final session = await ref.read(authProvider.notifier).fresh();
      if (session != null) await op(session, ref.read(supabaseProvider));
    } catch (_) {
      /* Retried implicitly at the next sign-in merge. */
    }
  }

  Future<void> toggle(String id) async {
    await _mutate((current) {
      final favorites = {...current.favorites};
      if (!favorites.add(id)) favorites.remove(id);
      return GuestData(favorites: favorites, history: current.history);
    });
    final added = state.favorites.contains(id);
    unawaited(
      _remote(
        (s, api) => added
            ? api.insert(s, 'favorites', {
                'user_id': s.userId,
                'collection_id': id,
              }, 'user_id,collection_id')
            : api.delete(s, 'favorites', 'collection_id=eq.$id'),
      ),
    );
  }

  Future<void> recordScan(String id) async {
    final visit = Visit(
      id: _uuid(),
      collectionId: id,
      visitedAt: DateTime.now().toUtc().toIso8601String(),
    );
    await _mutate(
      (current) => GuestData(
        favorites: current.favorites,
        history: [visit, ...current.history],
      ),
    );
    unawaited(
      _remote(
        (s, api) => api.insert(s, 'visit_histories', {
          'id': visit.id,
          'user_id': s.userId,
          'collection_id': id,
          'visited_at': visit.visitedAt,
        }, 'id'),
      ),
    );
  }

  Future<void> removeVisit(String eventId) async {
    await _mutate(
      (current) => GuestData(
        favorites: current.favorites,
        history: current.history.where((e) => e.id != eventId).toList(),
      ),
    );
    unawaited(
      _remote((s, api) => api.delete(s, 'visit_histories', 'id=eq.$eventId')),
    );
  }

  /// Right after sign-in: upload what the visitor collected as a guest, pull the
  /// account's own data, and keep the union on this device.
  Future<void> adoptGuest() async {
    final guest = _read('guest.v1.$_base');
    final session = await ref.read(authProvider.notifier).fresh();
    if (session == null) return;
    final api = ref.read(supabaseProvider);
    var favorites = {...state.favorites, ...guest.favorites};
    var history = [...state.history];
    try {
      final remoteFavorites = (await api.select(
        session,
        'favorites',
        'select=collection_id',
      )).map((e) => e['collection_id'] as String).toSet();
      final remoteVisits =
          (await api.select(
            session,
            'visit_histories',
            'select=id,collection_id,visited_at&order=visited_at.desc&limit=200',
          )).map(
            (e) => Visit(
              id: e['id'] as String,
              collectionId: e['collection_id'] as String,
              visitedAt: e['visited_at'] as String,
            ),
          );
      final known = remoteVisits.map((v) => v.id).toSet();
      for (final id in guest.favorites.difference(remoteFavorites)) {
        try {
          await api.insert(session, 'favorites', {
            'user_id': session.userId,
            'collection_id': id,
          }, 'user_id,collection_id');
        } catch (_) {
          /* e.g. an item the server no longer lists */
        }
      }
      for (final v in guest.history.where((v) => !known.contains(v.id))) {
        try {
          await api.insert(session, 'visit_histories', {
            'id': v.id,
            'user_id': session.userId,
            'collection_id': v.collectionId,
            'visited_at': v.visitedAt,
          }, 'id');
        } catch (_) {}
      }
      favorites = {...favorites, ...remoteFavorites};
      history = [...history, ...remoteVisits];
      await ref.read(preferencesProvider).remove('guest.v1.$_base');
    } catch (_) {
      /* Offline: keep the local union; the next sign-in merges again. */
    }
    final seen = <String>{};
    final merged = [...history, ...guest.history]
      ..sort(
        (a, b) =>
            DateTime.parse(b.visitedAt).compareTo(DateTime.parse(a.visitedAt)),
      );
    await _save(
      GuestData(
        favorites: favorites,
        history: merged.where((v) => seen.add(v.id)).toList(),
      ),
    );
  }
}

final guestProvider = NotifierProvider<GuestStore, GuestData>(GuestStore.new);
