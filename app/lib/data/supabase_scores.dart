import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'account_repository.dart';
import 'challenge_repository.dart';
import 'deadline_http_client.dart';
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

class SupabaseScores implements AccountRepository, LogoutRepository {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static bool get configured => url.isNotEmpty && key.isNotEmpty;
  late final storage = _SecureSessionStore(
    'forest.session.${Uri.encodeComponent(url)}',
  );
  Future<void> Function(String)? onGuestReady;
  final deadline = const Duration(seconds: 10);

  Future<Map<String, dynamic>> leaderboard(String id, int version) =>
      _readLevel('get_leaderboard', id, version);

  Future<Map<String, dynamic>> levelStats(String id, int version) =>
      _readLevel('get_level_stats', id, version);

  Future<Map<String, dynamic>> myLevelBest(String id, int version) async {
    final auth = await _auth();
    final owner = auth.currentUser?.id;
    if (owner == null) return {'best': null};
    await _checkSource(auth, owner, refresh: true);
    final token = auth.currentSession?.accessToken;
    if (token == null) throw const AccountFailure('session_changed');
    final result = await _readLevel(
      'get_my_level_best',
      id,
      version,
      token: token,
    );
    await _checkSource(auth, owner, refresh: false);
    return result;
  }

  Future<Map<String, dynamic>> _readLevel(
    String rpc,
    String id,
    int version, {
    String? token,
  }) async {
    final rest = PostgrestClient(
      '$url/rest/v1',
      headers: {
        'apikey': key,
        if (token != null) 'Authorization': 'Bearer $token',
      },
      requestTimeout: deadline,
      retryEnabled: false,
    );
    try {
      return await rest.rpc<Map<String, dynamic>>(
        rpc,
        params: {'p_level_id': id, 'p_level_version': version},
      );
    } finally {
      await rest.dispose();
    }
  }

  Future<ChallengeSession?> challengeSession({bool allowGuest = false}) async {
    final auth = await _auth();
    if (auth.currentSession == null) {
      if (!allowGuest) return null;
      await account(createGuest: true);
    }
    final owner = auth.currentUser!.id;
    var token = auth.currentSession!.accessToken;
    Future<Map<String, dynamic>> request(
      String name,
      Map<String, dynamic> params, {
      bool edge = false,
    }) async {
      if (auth.currentUser?.id != owner) {
        throw const ChallengeFailure('SESSION_CHANGED');
      }
      Future<Map<String, dynamic>> send() async {
        if (edge) {
          final client = FunctionsClient('$url/functions/v1', {
            'apikey': key,
            'Authorization': 'Bearer $token',
          });
          try {
            final response = await client
                .invoke(name, body: params)
                .timeout(deadline);
            return Map<String, dynamic>.from(response.data as Map);
          } finally {
            await client.dispose();
          }
        }
        return _rpc(name, params, token);
      }

      try {
        Map<String, dynamic> result;
        try {
          result = await send();
        } on PostgrestException catch (error) {
          if (!const {'PGRST301', 'PGRST303', 'PT401'}.contains(error.code)) {
            rethrow;
          }
          final refreshed = (await auth.refreshSession()).session;
          if (refreshed == null || refreshed.user.id != owner) {
            throw const ChallengeFailure('SESSION_CHANGED');
          }
          token = refreshed.accessToken;
          result = await send();
        } on FunctionException catch (error) {
          if (error.status != 401) rethrow;
          final refreshed = (await auth.refreshSession()).session;
          if (refreshed == null || refreshed.user.id != owner) {
            throw const ChallengeFailure('SESSION_CHANGED');
          }
          token = refreshed.accessToken;
          result = await send();
        }
        if (auth.currentUser?.id != owner) {
          throw const ChallengeFailure('SESSION_CHANGED');
        }
        return result;
      } on PostgrestException catch (error) {
        throw ChallengeFailure(
          error.message,
          permanent: const {
            'PT400',
            'PT403',
            'PT404',
            'PT409',
            'PT410',
            'PT413',
            'PT422',
          }.contains(error.code),
        );
      } on FunctionException catch (error) {
        final data = error.details;
        throw ChallengeFailure(
          data is Map ? '${data['message']}' : 'SERVER_ERROR',
          permanent: const {
            400,
            403,
            404,
            409,
            410,
            413,
            422,
          }.contains(error.status),
        );
      }
    }

    return ChallengeSession(
      owner,
      (name, params) => request(name, params),
      (params) => request('submit-challenge', params, edge: true),
      () => auth.currentUser?.id == owner,
    );
  }

  Future<Map<String, dynamic>> _rpc(
    String name,
    Map<String, dynamic> params,
    String token,
  ) async {
    final rest = PostgrestClient(
      '$url/rest/v1',
      headers: {'apikey': key, 'Authorization': 'Bearer $token'},
      requestTimeout: deadline,
      retryEnabled: false,
    );
    try {
      return await rest.rpc<Map<String, dynamic>>(name, params: params);
    } finally {
      await rest.dispose();
    }
  }

  Future<GoTrueClient>? _initializing;

  Future<GoTrueClient> _auth() =>
      _initializing ??= _initialize().onError<Object>((error, stack) {
        _initializing = null;
        Error.throwWithStackTrace(error, stack);
      });

  Future<GoTrueClient> _initialize() async {
    final instance = await Supabase.initialize(
      url: url,
      publishableKey: key,
      debug: false,
      httpClient: DeadlineHttpClient(deadline: deadline),
      authOptions: FlutterAuthClientOptions(
        localStorage: storage,
        detectSessionInUri: false,
        autoRefreshToken: true,
      ),
    );
    return instance.client.auth;
  }

  OnlineAccount _onlineAccount(User user) =>
      OnlineAccount(user.id, guest: user.isAnonymous, email: user.email);

  @override
  Future<OnlineAccount?> account({bool createGuest = false}) async {
    final auth = await _auth();
    if (createGuest && auth.currentSession == null) {
      return _authAction(() async {
        final response = await auth.signInAnonymously();
        final session = response.session;
        if (session == null) throw const AccountFailure('session_changed');
        await storage.persistSession(jsonEncode(session.toJson()));
        await onGuestReady?.call(session.user.id);
        return _onlineAccount(session.user);
      });
    }
    final user = auth.currentUser;
    return user == null ? null : _onlineAccount(user);
  }

  @override
  Future<void> sendCode(
    EmailMode mode,
    String email, {
    String? sourceId,
    bool resend = false,
  }) => _authAction(() async {
    final auth = await _auth();
    await _checkSource(auth, sourceId, refresh: mode == EmailMode.link);
    if (mode == EmailMode.signIn) {
      await auth.signInWithOtp(email: email, shouldCreateUser: false);
    } else {
      if (sourceId == null || auth.currentUser?.isAnonymous != true) {
        throw const AccountFailure('session_changed');
      }
      if (resend) {
        await auth.resend(email: email, type: OtpType.emailChange);
      } else {
        await auth.updateUser(UserAttributes(email: email));
      }
    }
  });

  @override
  Future<OnlineAccount> verifyCode(
    EmailMode mode,
    String email,
    String code, {
    String? sourceId,
  }) => _authAction(() async {
    final auth = await _auth();
    final linking = mode == EmailMode.link;
    await _checkSource(auth, sourceId, refresh: linking);
    if (linking && sourceId == null) {
      throw const AccountFailure('session_changed');
    }
    final response = await auth.verifyOTP(
      email: email,
      token: code,
      type: linking ? OtpType.emailChange : OtpType.email,
    );
    final session = response.session;
    if (session == null) throw const AccountFailure('link_pending');
    if (linking && session.user.id != sourceId) {
      throw const AccountFailure('session_changed');
    }
    final verified = linking
        ? (await auth.getUser(session.accessToken)).user
        : session.user;
    if (verified == null ||
        verified.isAnonymous ||
        verified.emailConfirmedAt == null ||
        verified.email?.toLowerCase() != email.toLowerCase()) {
      throw const AccountFailure('link_pending');
    }
    await storage.persistSession(
      jsonEncode(session.copyWith(user: verified).toJson()),
    );
    return _onlineAccount(verified);
  });

  Future<void> _checkSource(
    GoTrueClient auth,
    String? sourceId, {
    required bool refresh,
  }) async {
    if (auth.currentUser?.id != sourceId) {
      throw const AccountFailure('session_changed');
    }
    if (refresh && auth.currentSession?.isExpired == true) {
      await auth.refreshSession();
      if (auth.currentUser?.id != sourceId) {
        throw const AccountFailure('session_changed');
      }
    }
  }

  Future<T> _authAction<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthRetryableFetchException {
      throw const AccountFailure('network_error');
    } on AuthSessionMissingException {
      throw const AccountFailure('session_changed');
    } on AuthException catch (error) {
      throw AccountFailure(error.code ?? 'auth_error');
    }
  }

  Future<ChallengeSession?> dailySession() async {
    final auth = await _auth();
    if (auth.currentSession == null) await account(createGuest: true);
    final owner = auth.currentUser!.id;
    Future<Map<String, dynamic>> invoke(
      String operation,
      Map<String, dynamic> payload,
    ) async {
      await _checkSource(auth, owner, refresh: true);
      Future<Map<String, dynamic>> send() async {
        final client = FunctionsClient('$url/functions/v1', {
          'apikey': key,
          'Authorization': 'Bearer ${auth.currentSession!.accessToken}',
        });
        try {
          final result = await client
              .invoke(
                'daily-challenge',
                body: {...payload, 'operation': operation},
              )
              .timeout(deadline);
          return Map<String, dynamic>.from(result.data as Map);
        } finally {
          await client.dispose();
        }
      }

      try {
        Map<String, dynamic> result;
        try {
          result = await send();
        } on FunctionException catch (e) {
          if (e.status != 401) rethrow;
          await auth.refreshSession();
          await _checkSource(auth, owner, refresh: false);
          result = await send();
        }
        await _checkSource(auth, owner, refresh: false);
        return result;
      } on FunctionException catch (e) {
        throw ChallengeFailure(
          e.details is Map
              ? '${(e.details as Map)['message']}'
              : 'SERVER_ERROR',
          permanent: e.status == 410,
        );
      }
    }

    return ChallengeSession(
      owner,
      (name, payload) => invoke(name, payload),
      (payload) => invoke('submit', payload),
      () => auth.currentUser?.id == owner,
    );
  }

  @override
  Future<void> logOut() async {
    final auth = await _auth();
    try {
      await auth.signOut(scope: SignOutScope.local);
    } on AuthRetryableFetchException {
      // SDK has already removed its local session; remote revocation can fail offline.
    } finally {
      if (auth.currentSession == null) await storage.removePersistedSession();
    }
  }

  Future<ScoreSession?> openSession({required bool allowGuest}) async {
    final auth = await _auth();
    var session = auth.currentSession;
    if (session == null) {
      if (!allowGuest) return null;
      session = (await auth.signInAnonymously()).session;
    } else if (session.isExpired) {
      session = (await auth.refreshSession()).session;
    }
    if (session == null) return null;
    // Persist the returned identity before binding a durable outbox entry to it.
    await storage.persistSession(jsonEncode(session.toJson()));
    if (session.user.isAnonymous) await onGuestReady?.call(session.user.id);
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
          final refreshed = (await auth.refreshSession()).session;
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
