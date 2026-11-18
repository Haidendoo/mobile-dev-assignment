import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'score_publisher.dart';

class _SecureSessionStore extends LocalStorage {
  _SecureSessionStore(this.key);
  final String key;
  final storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() => storage.containsKey(key: key);
  @override
  Future<String?> accessToken() => storage.read(key: key);
  @override
  Future<void> removePersistedSession() => storage.delete(key: key);
  @override
  Future<void> persistSession(String value) =>
      storage.write(key: key, value: value);
}

class SupabaseScores {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static bool get configured => url.isNotEmpty && key.isNotEmpty;
  late final storage = _SecureSessionStore(
    'forest.session.${Uri.encodeComponent(url)}',
  );
  final deadline = const Duration(seconds: 10);

  Future<Map<String, dynamic>> leaderboard(String id, int version) async {
    final rest = PostgrestClient(
      '$url/rest/v1',
      headers: {'apikey': key},
      requestTimeout: deadline,
      retryEnabled: false,
    );
    try {
      return await rest.rpc<Map<String, dynamic>>(
        'get_leaderboard',
        params: {'p_level_id': id, 'p_level_version': version},
      );
    } finally {
      await rest.dispose();
    }
  }

  Future<ScoreSession?> openSession({required bool allowGuest}) async {
    final instance = await Supabase.initialize(
      url: url,
      publishableKey: key,
      debug: false,
      authOptions: FlutterAuthClientOptions(
        localStorage: storage,
        detectSessionInUri: false,
        autoRefreshToken: true,
      ),
    );
    final auth = instance.client.auth;
    var session = auth.currentSession;
    if (session == null) {
      if (!allowGuest) return null;
      session = (await auth.signInAnonymously().timeout(deadline)).session;
    } else if (session.isExpired) {
      session = (await auth.refreshSession().timeout(deadline)).session;
    }
    if (session == null) return null;
    // Persist the returned identity before binding a durable outbox entry to it.
    await storage.persistSession(jsonEncode(session.toJson()));
    final owner = session.user.id;
    var accessToken = session.accessToken;
    return ScoreSession(owner, (payload) async {
      if (auth.currentUser?.id != owner) throw StateError('Account changed.');
      // Pin the JWT per request so an account switch cannot publish as another owner.
      final rest = PostgrestClient(
        '$url/rest/v1',
        headers: {'apikey': key, 'Authorization': 'Bearer $accessToken'},
        requestTimeout: deadline,
        retryEnabled: false,
      );
      try {
        return await rest.rpc<Map<String, dynamic>>(
          'submit_score',
          params: payload,
        );
      } on PostgrestException catch (error) {
        if (const {'PT400', 'PT404', 'PT409'}.contains(error.code)) {
          throw const ScoreRejected();
        }
        if (error.code == 'PGRST301' ||
            error.code == 'PGRST303' ||
            error.code == 'PT401') {
          final refreshed = (await auth.refreshSession().timeout(deadline))
              .session;
          if (refreshed == null || refreshed.user.id != owner) rethrow;
          accessToken = refreshed.accessToken;
          rest.setAuth(accessToken);
          return await rest.rpc<Map<String, dynamic>>(
            'submit_score',
            params: payload,
          );
        }
        rethrow;
      } finally {
        await rest.dispose();
      }
    });
  }
}
