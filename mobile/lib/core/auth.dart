import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Supabase project the app signs in against. Both values are public by design
/// (the publishable key is protected by row-level security, never a secret key).
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);
bool get authAvailable =>
    supabaseUrl.startsWith('https://') && supabasePublishableKey.isNotEmpty;

class AuthSession {
  AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.userId,
    required this.email,
    required this.displayName,
  });
  final String accessToken, refreshToken, userId, email, displayName;
  final int expiresAt; // epoch seconds
  bool get expiringSoon =>
      DateTime.now().millisecondsSinceEpoch / 1000 > expiresAt - 60;
  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'expires_at': expiresAt,
    'user_id': userId,
    'email': email,
    'display_name': displayName,
  };
  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    accessToken: json['access_token'] as String,
    refreshToken: json['refresh_token'] as String,
    expiresAt: (json['expires_at'] as num).toInt(),
    userId: json['user_id'] as String,
    email: json['email'] as String,
    displayName: json['display_name'] as String? ?? '',
  );

  /// Builds a session from a Supabase `/auth/v1/token` or `/signup` response.
  static AuthSession? fromResponse(Map<String, dynamic> data) {
    final token = data['access_token'];
    final user = data['user'];
    if (token is! String || user is! Map) return null;
    final meta = user['user_metadata'];
    final expires =
        (data['expires_at'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch ~/ 1000 +
            ((data['expires_in'] as num?)?.toInt() ?? 3600);
    return AuthSession(
      accessToken: token,
      refreshToken: data['refresh_token'] as String? ?? '',
      expiresAt: expires,
      userId: user['id'] as String,
      email: user['email'] as String? ?? '',
      displayName: meta is Map ? (meta['display_name'] as String? ?? '') : '',
    );
  }
}

enum AuthProblem {
  badCredentials,
  emailTaken,
  weakPassword,
  needsConfirmation,
  offline,
  demoAccount,
  unknown,
}

class AuthException implements Exception {
  AuthException(this.problem);
  final AuthProblem problem;
}

/// Plain HTTPS calls to Supabase Auth and PostgREST. The user's own token is
/// sent, so row-level security decides what each account can see.
class SupabaseClientLite {
  SupabaseClientLite({Dio? dio, String? url, String? key})
    : url = (url ?? supabaseUrl).replaceFirst(RegExp(r'/$'), ''),
      key = key ?? supabasePublishableKey,
      dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              validateStatus: (_) => true,
            ),
          );
  final Dio dio;
  final String url, key;

  Options _options([String? token, Map<String, String>? extra]) => Options(
    headers: {
      'apikey': key,
      if (token != null) 'Authorization': 'Bearer $token',
      ...?extra,
    },
    contentType: 'application/json',
  );

  Future<Response<dynamic>> _call(
    Future<Response<dynamic>> Function() send,
  ) async {
    try {
      return await send();
    } on DioException {
      throw AuthException(AuthProblem.offline);
    }
  }

  Map<String, dynamic> _json(Response<dynamic> r) =>
      r.data is Map ? Map<String, dynamic>.from(r.data as Map) : {};

  AuthProblem _problem(Response<dynamic> r) {
    final body = _json(r);
    final code = '${body['error_code'] ?? body['code'] ?? ''}';
    if (code == 'invalid_credentials') return AuthProblem.badCredentials;
    if (code == 'email_not_confirmed') return AuthProblem.needsConfirmation;
    if (code == 'user_already_exists' || code == 'email_exists') {
      return AuthProblem.emailTaken;
    }
    if (code == 'weak_password') return AuthProblem.weakPassword;
    if (r.statusCode == 400 &&
        '${body['msg'] ?? body['error_description']}'.contains(
          'Invalid login',
        )) {
      return AuthProblem.badCredentials;
    }
    return AuthProblem.unknown;
  }

  Future<AuthSession> signIn(String email, String password) async {
    final r = await _call(
      () => dio.post(
        '$url/auth/v1/token',
        queryParameters: {'grant_type': 'password'},
        data: jsonEncode({'email': email, 'password': password}),
        options: _options(),
      ),
    );
    final session = r.statusCode == 200
        ? AuthSession.fromResponse(_json(r))
        : null;
    if (session == null) throw AuthException(_problem(r));
    return session;
  }

  /// Returns null when the project requires e-mail confirmation first.
  Future<AuthSession?> signUp(
    String email,
    String password,
    String name,
  ) async {
    final r = await _call(
      () => dio.post(
        '$url/auth/v1/signup',
        data: jsonEncode({
          'email': email,
          'password': password,
          'data': {'display_name': name},
        }),
        options: _options(),
      ),
    );
    if (r.statusCode != 200) throw AuthException(_problem(r));
    return AuthSession.fromResponse(_json(r));
  }

  Future<AuthSession?> refresh(AuthSession old) async {
    final r = await _call(
      () => dio.post(
        '$url/auth/v1/token',
        queryParameters: {'grant_type': 'refresh_token'},
        data: jsonEncode({'refresh_token': old.refreshToken}),
        options: _options(),
      ),
    );
    if (r.statusCode == 200) return AuthSession.fromResponse(_json(r));
    if (r.statusCode == 400 || r.statusCode == 401) return null; // revoked
    throw AuthException(AuthProblem.unknown);
  }

  /// Looks successful for any address: the server never reveals which e-mail
  /// addresses have an account.
  Future<void> sendPasswordReset(String email) async {
    final r = await _call(
      () => dio.post(
        '$url/auth/v1/recover',
        data: jsonEncode({'email': email}),
        options: _options(),
      ),
    );
    if (r.statusCode == null || r.statusCode! >= 400) {
      throw AuthException(AuthProblem.unknown);
    }
  }

  /// Deletes the signed-in account on the server (favorites and history go
  /// with it). The shared demo account is refused by the database.
  Future<void> deleteAccount(AuthSession s) async {
    final r = await _call(
      () => dio.post(
        '$url/rest/v1/rpc/delete_my_account',
        data: '{}',
        options: _options(s.accessToken),
      ),
    );
    if (r.statusCode == 401) throw AuthException(AuthProblem.badCredentials);
    if (r.statusCode == null || r.statusCode! >= 300) {
      final text = '${_json(r)['message'] ?? ''}';
      throw AuthException(
        text.contains('demo_account')
            ? AuthProblem.demoAccount
            : AuthProblem.unknown,
      );
    }
  }

  Future<void> signOut(AuthSession session) async {
    try {
      await dio.post(
        '$url/auth/v1/logout',
        queryParameters: {'scope': 'local'},
        options: _options(session.accessToken),
      );
    } catch (_) {
      /* Local sign-out must work offline. */
    }
  }

  Future<List<Map<String, dynamic>>> select(
    AuthSession s,
    String table,
    String query,
  ) async {
    final r = await _call(
      () => dio.get(
        '$url/rest/v1/$table?$query',
        options: _options(s.accessToken),
      ),
    );
    if (r.statusCode == 401) throw AuthException(AuthProblem.badCredentials);
    if (r.statusCode != 200 || r.data is! List) {
      throw AuthException(AuthProblem.unknown);
    }
    return (r.data as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> insert(
    AuthSession s,
    String table,
    Map<String, dynamic> row,
    String conflict,
  ) async {
    final r = await _call(
      () => dio.post(
        '$url/rest/v1/$table?on_conflict=$conflict',
        data: jsonEncode(row),
        options: _options(s.accessToken, {
          'Prefer': 'resolution=ignore-duplicates,return=minimal',
        }),
      ),
    );
    if (r.statusCode == 401) throw AuthException(AuthProblem.badCredentials);
    if (r.statusCode == null || r.statusCode! >= 300) {
      throw AuthException(AuthProblem.unknown);
    }
  }

  Future<void> delete(AuthSession s, String table, String filter) async {
    final r = await _call(
      () => dio.delete(
        '$url/rest/v1/$table?$filter',
        options: _options(s.accessToken),
      ),
    );
    if (r.statusCode == 401) throw AuthException(AuthProblem.badCredentials);
    if (r.statusCode == null || r.statusCode! >= 300) {
      throw AuthException(AuthProblem.unknown);
    }
  }
}

final supabaseProvider = Provider((ref) => SupabaseClientLite());

const _sessionKey = 'auth.v1';

class AuthController extends Notifier<AuthSession?> {
  @override
  AuthSession? build() {
    if (!authAvailable) return null;
    try {
      final raw = ref.read(preferencesProvider).getString(_sessionKey);
      if (raw != null) return AuthSession.fromJson(jsonDecode(raw));
    } catch (_) {
      /* A corrupt session just means signing in again. */
    }
    return null;
  }

  Future<void> _store(AuthSession? next) async {
    final prefs = ref.read(preferencesProvider);
    if (next == null) {
      await prefs.remove(_sessionKey);
    } else {
      await prefs.setString(_sessionKey, jsonEncode(next.toJson()));
    }
    state = next;
  }

  Future<void> signIn(String email, String password) async {
    final session = await ref
        .read(supabaseProvider)
        .signIn(email.trim(), password);
    await _adopt(session);
  }

  /// Returns false when the account was created but needs e-mail confirmation.
  Future<bool> signUp(String email, String password, String name) async {
    final client = ref.read(supabaseProvider);
    final session = await client.signUp(email.trim(), password, name.trim());
    if (session == null) return false;
    await _adopt(session);
    return true;
  }

  Future<void> _adopt(AuthSession session) => _store(session);

  Future<void> signOut() async {
    final current = state;
    await _store(null);
    if (current != null) await ref.read(supabaseProvider).signOut(current);
  }

  Future<void> requestPasswordReset(String email) =>
      ref.read(supabaseProvider).sendPasswordReset(email.trim());

  /// Removes the account on the server, then every local trace of it.
  Future<void> deleteAccount() async {
    final current = await fresh();
    if (current == null) throw AuthException(AuthProblem.badCredentials);
    await ref.read(supabaseProvider).deleteAccount(current);
    final prefs = ref.read(preferencesProvider);
    for (final key in prefs.getKeys().toList()) {
      if (key.startsWith('user.v1.${current.userId}.')) {
        await prefs.remove(key);
      }
    }
    await _store(null);
  }

  /// A valid token for the next request, refreshing it when it is about to
  /// expire. Returns null (and signs out) when the refresh token was revoked.
  Future<AuthSession?> fresh() async {
    final current = state;
    if (current == null || !current.expiringSoon) return current;
    final next = await ref.read(supabaseProvider).refresh(current);
    if (next == null) {
      await _store(null);
      return null;
    }
    await _store(next);
    return next;
  }
}

final authProvider = NotifierProvider<AuthController, AuthSession?>(
  AuthController.new,
);
