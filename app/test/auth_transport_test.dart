import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:forest_sokoban/data/deadline_http_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => HttpOverrides.global = null);

  for (final stalledBody in [false, true]) {
    test(
      'Auth ${stalledBody ? 'body' : 'headers'} timeout closes the request; next call recovers',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        var calls = 0;
        server.listen((request) async {
          calls++;
          if (calls == 1) {
            if (stalledBody) {
              request.response.contentLength = 100;
              request.response.write('partial');
              await request.response.flush();
            }
            return;
          }
          request.response.write('recovered');
          await request.response.close();
        });
        final client = DeadlineHttpClient(
          deadline: const Duration(milliseconds: 100),
        );
        addTearDown(client.close);
        final url = Uri.parse('http://127.0.0.1:${server.port}/auth');
        await expectLater(client.get(url), throwsA(isA<TimeoutException>()));
        expect((await client.get(url)).body, 'recovered');
        expect(calls, 2);
      },
    );
  }

  test('expired SDK refresh recovers in the same client after a hung offline request', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final firstRequest = Completer<void>();
    var online = false;
    var requests = 0;
    const owner = 'fixture-owner';
    final user = {
      'id': owner,
      'aud': 'authenticated',
      'role': 'authenticated',
      'created_at': '2026-12-03T00:00:00Z',
      'is_anonymous': false,
    };
    String jwt(int expires) {
      String encode(Object value) =>
          base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
      return '${encode({'alg': 'none'})}.${encode({'sub': owner, 'exp': expires})}.fixture';
    }

    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    server.listen((request) async {
      requests++;
      if (!firstRequest.isCompleted) firstRequest.complete();
      if (!online) return;
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'access_token': jwt(now + 3600),
          'refresh_token': 'fixture-refresh',
          'token_type': 'bearer',
          'expires_in': 3600,
          'user': user,
        }),
      );
      await request.response.close();
    });
    final client = DeadlineHttpClient(
      deadline: const Duration(milliseconds: 100),
    );
    addTearDown(client.close);
    final auth = GoTrueClient(
      url: 'http://127.0.0.1:${server.port}',
      httpClient: client,
      autoRefreshToken: false,
    );
    addTearDown(auth.dispose);
    await auth.setInitialSession(
      jsonEncode({
        'access_token': jwt(now - 300),
        'refresh_token': 'fixture-refresh',
        'token_type': 'bearer',
        'user': user,
      }),
    );
    expect(auth.currentSession!.isExpired, isTrue);
    final refresh = auth.refreshSession();
    final shared = auth.refreshSession();
    await firstRequest.future;
    await Future<void>.delayed(const Duration(milliseconds: 150));
    online = true;
    final results = await Future.wait([refresh, shared])
        .timeout(const Duration(seconds: 4));
    expect(results.every((r) => r.session?.user.id == owner), isTrue);
    expect(auth.currentSession!.isExpired, isFalse);
    expect(auth.currentUser!.id, owner);
    expect(requests, 2);
  });
}
