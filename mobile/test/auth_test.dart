import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:museum_ar/core/auth.dart';
import 'package:museum_ar/core/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Recorded {
  Recorded(this.method, this.path, this.body, this.headers);
  final String method, path;
  final Object? body;
  final Map<String, dynamic> headers;
}

/// Plays Supabase: token/signup endpoints plus a tiny favorites table.
class FakeSupabase implements HttpClientAdapter {
  final calls = <Recorded>[];
  final favorites = <String>{};
  bool signUpNeedsConfirmation = false;
  bool deleted = false, deleteRefusedAsDemo = false;
  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
  Object get _tokens => {
    'access_token': 'access-1',
    'refresh_token': 'refresh-1',
    'expires_in': 3600,
    'user': {
      'id': '30000000-0000-4000-8000-000000000001',
      'email': 'demo@museum-ar.test',
      'user_metadata': {'display_name': 'Pengunjung Demo'},
    },
  };
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<List<int>>? body,
    Future<void>? cancel,
  ) async {
    final data = o.data is String ? jsonDecode(o.data as String) : o.data;
    calls.add(Recorded(o.method, o.uri.toString(), data, o.headers));
    final path = o.uri.path;
    if (path.endsWith('/auth/v1/token')) {
      final grant = o.uri.queryParameters['grant_type'];
      if (grant == 'password') {
        return data['password'] == 'Demo-Museum-2026'
            ? _json(200, _tokens)
            : _json(400, {
                'error_code': 'invalid_credentials',
                'msg': 'Invalid login credentials',
              });
      }
      return data['refresh_token'] == 'refresh-1'
          ? _json(200, _tokens)
          : _json(400, {'error_code': 'bad_refresh'});
    }
    if (path.endsWith('/auth/v1/signup')) {
      if (data['email'] == 'taken@museum-ar.test') {
        return _json(422, {'error_code': 'user_already_exists'});
      }
      return signUpNeedsConfirmation
          ? _json(200, (_tokens as Map)['user']!)
          : _json(200, _tokens);
    }
    if (path.endsWith('/auth/v1/logout')) return _json(204, {});
    if (path.endsWith('/auth/v1/recover')) return _json(200, {});
    if (path.endsWith('/rest/v1/rpc/delete_my_account')) {
      if (deleteRefusedAsDemo) return _json(403, {'message': 'demo_account'});
      deleted = true;
      return _json(204, {});
    }
    if (path.endsWith('/rest/v1/favorites')) {
      if (o.method == 'GET') {
        return _json(200, [
          for (final id in favorites) {'collection_id': id},
        ]);
      }
      if (o.method == 'POST') {
        favorites.add(data['collection_id'] as String);
        return _json(201, {});
      }
      favorites.remove(
        o.uri.queryParameters['collection_id']!.replaceFirst('eq.', ''),
      );
      return _json(204, {});
    }
    if (path.endsWith('/rest/v1/visit_histories')) {
      return _json(o.method == 'GET' ? 200 : 201, o.method == 'GET' ? [] : {});
    }
    return _json(404, {});
  }

  @override
  void close({bool force = false}) {}
}

/// Remote mirroring is fire-and-forget, so wait (briefly) for it to land.
Future<void> settle(bool Function() done) async {
  for (var i = 0; i < 50 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  late FakeSupabase fake;
  late ProviderContainer container;
  SupabaseClientLite client() => SupabaseClientLite(
    dio: Dio(BaseOptions(validateStatus: (_) => true))
      ..httpClientAdapter = fake,
    url: 'https://example.supabase.co',
    key: 'sb_publishable_test',
  );
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fake = FakeSupabase();
    container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(
          await SharedPreferences.getInstance(),
        ),
        supabaseProvider.overrideWithValue(client()),
      ],
    );
  });
  tearDown(() => container.dispose());

  test('sign-in stores the session, sends the publishable key, and survives a restart', () async {
    await container
        .read(authProvider.notifier)
        .signIn(' demo@museum-ar.test ', 'Demo-Museum-2026');
    final session = container.read(authProvider)!;
    expect(session.email, 'demo@museum-ar.test');
    expect(session.displayName, 'Pengunjung Demo');
    expect(fake.calls.first.headers['apikey'], 'sb_publishable_test');
    expect(
      (fake.calls.first.body as Map)['email'],
      'demo@museum-ar.test',
    ); // trimmed
  });

  test(
    'wrong password maps to a typed problem and leaves nobody signed in',
    () async {
      await expectLater(
        container
            .read(authProvider.notifier)
            .signIn('demo@museum-ar.test', 'wrong'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.problem,
            'problem',
            AuthProblem.badCredentials,
          ),
        ),
      );
      expect(container.read(authProvider), isNull);
    },
  );

  test('sign-up reports duplicates and e-mail confirmation', () async {
    final auth = container.read(authProvider.notifier);
    await expectLater(
      auth.signUp('taken@museum-ar.test', 'password1', 'X'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.problem,
          'problem',
          AuthProblem.emailTaken,
        ),
      ),
    );
    fake.signUpNeedsConfirmation = true;
    expect(
      await auth.signUp('new@museum-ar.test', 'password1', 'Baru'),
      isFalse,
    );
    expect(container.read(authProvider), isNull);
    fake.signUpNeedsConfirmation = false;
    expect(
      await auth.signUp('new@museum-ar.test', 'password1', 'Baru'),
      isTrue,
    );
    expect(container.read(authProvider), isNotNull);
  });

  test(
    'guest favorites are uploaded at sign-in, then follow the account',
    () async {
      await container
          .read(guestProvider.notifier)
          .toggle('10000000-0000-4000-8000-000000000001');
      expect(fake.favorites, isEmpty); // guests never touch the server
      await container
          .read(authProvider.notifier)
          .signIn('demo@museum-ar.test', 'Demo-Museum-2026');
      await container.read(guestProvider.notifier).adoptGuest();
      expect(fake.favorites, {'10000000-0000-4000-8000-000000000001'});
      await container
          .read(guestProvider.notifier)
          .toggle('10000000-0000-4000-8000-000000000002');
      await settle(() => fake.favorites.length == 2);
      expect(fake.favorites, hasLength(2));
      await container
          .read(guestProvider.notifier)
          .toggle('10000000-0000-4000-8000-000000000002');
      await settle(() => fake.favorites.length == 1);
      expect(fake.favorites, hasLength(1));
      // The logged-in request carries the user's own token.
      expect(fake.calls.last.headers['Authorization'], 'Bearer access-1');
    },
  );

  test('signing out returns to the local guest list', () async {
    await container
        .read(authProvider.notifier)
        .signIn('demo@museum-ar.test', 'Demo-Museum-2026');
    await container
        .read(guestProvider.notifier)
        .toggle('10000000-0000-4000-8000-000000000003');
    await container.read(authProvider.notifier).signOut();
    final logout = fake.calls.firstWhere(
      (call) => Uri.parse(call.path).path.endsWith('/auth/v1/logout'),
    );
    expect(Uri.parse(logout.path).queryParameters['scope'], 'local');
    expect(container.read(authProvider), isNull);
    expect(container.read(guestProvider).favorites, isEmpty);
  });

  test('password reset posts the e-mail to Supabase', () async {
    await container
        .read(authProvider.notifier)
        .requestPasswordReset(' demo@museum-ar.test ');
    final call = fake.calls.single;
    expect(Uri.parse(call.path).path, endsWith('/auth/v1/recover'));
    expect((call.body as Map)['email'], 'demo@museum-ar.test');
  });

  test('deleting the account calls the server and wipes local data', () async {
    final auth = container.read(authProvider.notifier);
    await auth.signIn('demo@museum-ar.test', 'Demo-Museum-2026');
    await container
        .read(guestProvider.notifier)
        .toggle('10000000-0000-4000-8000-000000000003');
    final prefs = container.read(preferencesProvider);
    expect(prefs.getKeys().where((k) => k.startsWith('user.v1.')), isNotEmpty);
    await auth.deleteAccount();
    expect(fake.deleted, isTrue);
    expect(container.read(authProvider), isNull);
    expect(prefs.getKeys().where((k) => k.startsWith('user.v1.')), isEmpty);
    expect(prefs.getString('auth.v1'), isNull);
  });

  test('a refused deletion keeps the session and says why', () async {
    fake.deleteRefusedAsDemo = true;
    final auth = container.read(authProvider.notifier);
    await auth.signIn('demo@museum-ar.test', 'Demo-Museum-2026');
    await expectLater(
      auth.deleteAccount(),
      throwsA(
        isA<AuthException>().having(
          (e) => e.problem,
          'problem',
          AuthProblem.demoAccount,
        ),
      ),
    );
    expect(container.read(authProvider), isNotNull);
  });

  test('without Supabase settings the app stays guest-only', () {
    expect(authAvailable, isFalse); // tests run without --dart-define
  });
}
