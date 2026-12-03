import 'dart:async';

import 'package:http/http.dart' as http;

/// Bounds the actual Auth transport, including a stalled response body.
/// Each request gets a fresh connection pool; timing out closes its sockets.
/// Requests are never replayed here: Auth owns refresh-token retry semantics.
class DeadlineHttpClient extends http.BaseClient {
  DeadlineHttpClient({
    this.deadline = const Duration(seconds: 10),
    http.Client Function()? createClient,
  }) : _createClient = createClient ?? http.Client.new;

  final Duration deadline;
  final http.Client Function() _createClient;
  final Set<http.Client> _active = {};
  bool _closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (_closed) throw http.ClientException('Client is closed.', request.url);
    final client = _createClient();
    _active.add(client);
    try {
      return await (() async {
        final response = await client.send(request);
        final bytes = await response.stream.toBytes();
        return http.StreamedResponse(
          Stream.value(bytes),
          response.statusCode,
          contentLength: bytes.length,
          request: response.request,
          headers: response.headers,
          isRedirect: response.isRedirect,
          persistentConnection: response.persistentConnection,
          reasonPhrase: response.reasonPhrase,
        );
      })().timeout(
        deadline,
        onTimeout: () {
          client.close();
          throw TimeoutException('Account connection timed out.', deadline);
        },
      );
    } finally {
      _active.remove(client);
      client.close();
    }
  }

  @override
  void close() {
    _closed = true;
    for (final client in _active.toList()) {
      client.close();
    }
    _active.clear();
    super.close();
  }
}
