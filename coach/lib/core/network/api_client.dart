import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../error/app_exception.dart';
import 'api_config.dart';
import 'certificate_pinning.dart';
import 'token_store.dart';
import '../observability/app_log.dart';

/// The one way the app talks to the FIT CLUB API.
///
/// Everything the screens need is here and nowhere else:
/// * one base URL, from [ApiConfig];
/// * the bearer token attached on every authenticated call;
/// * a single refresh-on-401 path shared by every caller, so ten screens
///   hitting an expired token cause one refresh and not ten;
/// * a timeout on every call;
/// * the API's error envelope turned into the app's own [AppException], with the
///   server's `code` preserved so callers can branch on it (`role_forbidden`,
///   `coach_not_approved`, `email_not_verified`, ...).
///
/// A caller gets the unwrapped `data` object or an [AppException]. It never sees
/// a socket error, a status code or the envelope itself.
class ApiClient {
  ApiClient({
    required TokenStore tokenStore,
    http.Client? httpClient,
    String? baseUrl,
    // A free instance that has gone to sleep takes tens of seconds to wake: a
    // read that gives up at twenty reads as "no data" on the screen.
    this.timeout = const Duration(seconds: 35),
    // A file is not a read: a clip on a slow connection takes longer than any
    // answer the app waits for, so uploads get their own, longer budget.
    this.uploadTimeout = const Duration(minutes: 2),
    // Nothing above this is worth sending: the server refuses it, and the
    // person waits for a refusal they could have been told at once.
    this.maxUploadBytes = 25 * 1024 * 1024,
    this.onTokensChanged,
    this.onSessionExpired,
  })  : _tokens = tokenStore,
        _http = httpClient ?? apiHttpClientFor(baseUrl ?? ApiConfig.normalizedBaseUrl),
        _baseUrl = baseUrl ?? ApiConfig.normalizedBaseUrl;

  final TokenStore _tokens;
  final http.Client _http;
  final String _baseUrl;
  final Duration timeout;

  /// How long a file upload may take before it gives up. Separate from
  /// [timeout], which is sized for a JSON answer.
  final Duration uploadTimeout;

  /// The largest file the app will send. The server's own limit is the same
  /// number, so a file refused here would have been refused there too.
  final int maxUploadBytes;

  /// Called after a successful refresh so the session layer can keep the new
  /// pair where it keeps the signed-in user.
  final void Function(String accessToken, String refreshToken)? onTokensChanged;

  /// Called once when refreshing is no longer possible: the session is over and
  /// the app must send the person back to sign in.
  final void Function()? onSessionExpired;

  Future<void>? _refreshing;

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalized');
    if (query == null || query.isEmpty) return uri;
    final cleaned = <String, String>{};
    query.forEach((key, value) {
      if (value == null) return;
      cleaned[key] = value is bool ? '$value' : '$value';
    });
    return uri.replace(queryParameters: {...uri.queryParameters, ...cleaned});
  }

  Future<Object?> get(String path, {Map<String, dynamic>? query, bool authenticated = true}) =>
      _send('GET', path, query: query, authenticated: authenticated);

  Future<Object?> post(String path, {Object? body, Map<String, dynamic>? query, bool authenticated = true}) =>
      _send('POST', path, body: body, query: query, authenticated: authenticated);

  Future<Object?> patch(String path, {Object? body, bool authenticated = true}) =>
      _send('PATCH', path, body: body, authenticated: authenticated);

  Future<Object?> put(String path, {Object? body, bool authenticated = true}) =>
      _send('PUT', path, body: body, authenticated: authenticated);

  Future<Object?> delete(String path, {Object? body, bool authenticated = true}) =>
      _send('DELETE', path, body: body, authenticated: authenticated);

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool authenticated = true,
    bool isRetry = false,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (authenticated) {
      final token = await _tokens.readAccessToken();
      if (token != null && token.isNotEmpty) headers['Authorization'] = 'Bearer $token';
    }

    // A read is safe to repeat: a timeout, a dropped socket or a 502 from a
    // cold instance is worth two more tries before the screen is told there is
    // nothing there. A write is never repeated.
    final attempts = method == 'GET' ? 3 : 1;
    http.StreamedResponse streamed;
    var attempt = 0;
    while (true) {
      attempt++;
      final request = http.Request(method, _uri(path, query));
      request.headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      try {
        streamed = await _http.send(request).timeout(timeout);
        if (streamed.statusCode >= 500 && attempt < attempts) {
          await Future<void>.delayed(Duration(milliseconds: 400 * attempt));
          continue;
        }
        break;
      } on TimeoutException {
        if (attempt < attempts) {
          await Future<void>.delayed(Duration(milliseconds: 400 * attempt));
          continue;
        }
        throw const AppException('The server took too long to answer.', code: 'timeout');
      } catch (error, stack) {
        AppLog.warn('api_client', error, stack);
        if (attempt < attempts) {
          await Future<void>.delayed(Duration(milliseconds: 400 * attempt));
          continue;
        }
        throw const AppException('No connection. Check your internet and try again.', code: 'network');
      }
    }

    final response = await http.Response.fromStream(streamed);
    final decoded = _decode(response.body);

    if (response.statusCode == 401 && authenticated && !isRetry) {
      final refreshed = await _refreshOnce();
      if (refreshed) {
        return _send(method, path, body: body, query: query, authenticated: authenticated, isRetry: true);
      }
      onSessionExpired?.call();
      throw const AppException('Your session ended. Sign in again.', code: 'session_expired');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
        return decoded['data'];
      }
      return decoded;
    }

    throw _errorFrom(response.statusCode, decoded);
  }

  /// A server-sent stream: every `data:` line the API writes, decoded.
  ///
  /// The request keeps the client's own budget for the answer's headers, not for
  /// the connection's life: a stream is meant to stay open. A 401 refreshes the
  /// token once, the same way a read does, and a refused stream throws so the
  /// caller can fall back to asking instead of listening.
  Stream<Map<String, dynamic>> events(
    String path, {
    Map<String, dynamic>? query,
    bool isRetry = false,
  }) async* {
    final headers = <String, String>{'Accept': 'text/event-stream'};
    final token = await _tokens.readAccessToken();
    if (token != null && token.isNotEmpty) headers['Authorization'] = 'Bearer $token';

    final request = http.Request('GET', _uri(path, query));
    request.headers.addAll(headers);
    final response = await _http.send(request).timeout(timeout);

    if (response.statusCode == 401 && !isRetry) {
      final refreshed = await _refreshOnce();
      if (refreshed) {
        yield* events(path, query: query, isRetry: true);
        return;
      }
      onSessionExpired?.call();
      throw const AppException('Your session ended. Sign in again.', code: 'session_expired');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AppException('The live chat is not available.', code: 'http_${response.statusCode}');
    }

    var pending = '';
    await for (final chunk in response.stream.transform(utf8.decoder)) {
      pending += chunk;
      var newline = pending.indexOf('\n');
      while (newline >= 0) {
        final line = pending.substring(0, newline).trimRight();
        pending = pending.substring(newline + 1);
        newline = pending.indexOf('\n');
        // Comments (": ping") keep the connection warm and carry nothing.
        if (!line.startsWith('data:')) continue;
        final payload = line.substring(5).trim();
        if (payload.isEmpty) continue;
        final decoded = _decode(payload);
        if (decoded is Map<String, dynamic>) yield decoded;
      }
    }
  }

  AppException _errorFrom(int status, Object? decoded) {
    if (decoded is Map<String, dynamic>) {
      final error = decoded['error'];
      if (error is Map<String, dynamic>) {
        final code = error['code'] as String? ?? 'http_$status';
        final message = error['message'] as String? ?? 'Something went wrong.';
        return AppException(message, code: code);
      }
    }
    if (status == 429) {
      return const AppException('Too many attempts. Try again in a minute.', code: 'too_many_requests');
    }
    return AppException('Request failed ($status).', code: 'http_$status');
  }

  Object? _decode(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (error, stack) {
      AppLog.warn('api_client', error, stack);
      return null;
    }
  }

  /// One refresh for the whole app: concurrent callers await the same future.
  Future<bool> _refreshOnce() {
    final inFlight = _refreshing;
    if (inFlight != null) {
      return inFlight.then((_) async => (await _tokens.readAccessToken()) != null);
    }
    final completer = Completer<void>();
    _refreshing = completer.future;
    unawaited(() async {
      try {
        final refreshToken = await _tokens.readRefreshToken();
        if (refreshToken == null || refreshToken.isEmpty) {
          await _tokens.clear();
          return;
        }
        final response = await _http
            .post(
              _uri('/api/v1/auth/refresh'),
              headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
              body: jsonEncode({'refresh_token': refreshToken}),
            )
            .timeout(timeout);
        if (response.statusCode != 200) {
          // Only a refusal ends the session. A 5xx or a 429 says nothing about
          // the refresh token: a server waking from sleep answers 502/503, and
          // clearing the pair for that signed a coach out of a session that was
          // still good every time he opened the app on a cold server.
          if (response.statusCode == 400 ||
              response.statusCode == 401 ||
              response.statusCode == 403) {
            await _tokens.clear();
          }
          return;
        }
        final decoded = _decode(response.body);
        final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
        if (data is Map<String, dynamic> && data['access_token'] is String && data['refresh_token'] is String) {
          final access = data['access_token'] as String;
          final refresh = data['refresh_token'] as String;
          await _tokens.save(accessToken: access, refreshToken: refresh);
          onTokensChanged?.call(access, refresh);
        } else {
          await _tokens.clear();
        }
      } catch (error, stack) {
        AppLog.warn('api_client', error, stack);
        // A refresh that fails for any reason leaves the session as it was;
        // the caller sees the 401 and the session layer signs the person out.
      } finally {
        completer.complete();
        _refreshing = null;
      }
    }());
    return completer.future.then((_) async => (await _tokens.readAccessToken()) != null);
  }

  /// A multipart upload: the API takes files as the `file` field. The bearer is
  /// the same one every call uses, and the error envelope is unwrapped the same
  /// way, so a caller never sees a status code.
  Future<Object?> uploadFile(String path,
      {required List<int> bytes, required String filename, String? contentType, bool isRetry = false}) async {
    if (bytes.length > maxUploadBytes) {
      throw AppException(
        'That file is too large to send (limit ${maxUploadBytes ~/ (1024 * 1024)} MB).',
        code: 'file_too_large',
      );
    }
    final token = await _tokens.readAccessToken();
    final request = http.MultipartRequest('POST', _uri(path));
    request.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.files.add(http.MultipartFile.fromBytes(
      'file',
      bytes,
      filename: filename,
      // The API rejects a file that arrives as application/octet-stream.
      contentType: contentType == null ? null : MediaType.parse(contentType),
    ));

    http.StreamedResponse streamed;
    try {
      streamed = await _http.send(request).timeout(uploadTimeout);
    } on TimeoutException {
      throw const AppException('The upload took too long.', code: 'timeout');
    } catch (error, stack) {
      AppLog.warn('api_client', error, stack);
      throw const AppException('No connection. Check your internet and try again.', code: 'network');
    }
    final response = await http.Response.fromStream(streamed);
    // A file that was refused for an expired token was never stored, so the
    // same upload can go again once with the fresh token. A second refusal is
    // the answer, and nothing is repeated after that.
    if (response.statusCode == 401 && !isRetry) {
      final refreshed = await _refreshOnce();
      if (refreshed) {
        return uploadFile(path,
            bytes: bytes, filename: filename, contentType: contentType, isRetry: true);
      }
      onSessionExpired?.call();
      throw const AppException('Your session ended. Sign in again.', code: 'session_expired');
    }
    final decoded = _decode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
        return decoded['data'];
      }
      return decoded;
    }
    throw _errorFrom(response.statusCode, decoded);
  }

  void close() => _http.close();
}
