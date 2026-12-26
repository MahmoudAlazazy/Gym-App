import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../error/app_exception.dart';
import 'api_config.dart';
import 'token_store.dart';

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
/// What one refresh attempt settled: a new pair, a refusal of the token, or no
/// answer at all. The last one must never end a session on its own.
enum _RefreshOutcome { renewed, refused, unavailable }

class ApiClient {
  ApiClient({
    required TokenStore tokenStore,
    http.Client? httpClient,
    String? baseUrl,
    // A free instance that has gone to sleep takes tens of seconds to wake: a
    // read that gives up at twenty reads as "no data" on the screen. Sixty is
    // the cold start itself, so the first attempt after a sleep can succeed
    // instead of being thrown away and retried.
    this.timeout = const Duration(seconds: 60),
    // A video is not a JSON call: the same twenty seconds that suit a read
    // would cut a phone's upload off halfway and leave him with nothing.
    this.uploadTimeout = const Duration(minutes: 5),
    this.onTokensChanged,
    this.onSessionExpired,
  })  : _tokens = tokenStore,
        _http = httpClient ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.normalizedBaseUrl;

  final TokenStore _tokens;
  final http.Client _http;
  final String _baseUrl;
  final Duration timeout;

  /// How long one file upload may take. Longer than [timeout] on purpose.
  final Duration uploadTimeout;

  /// Called after a successful refresh so the session layer can keep the new
  /// pair where it keeps the signed-in user.
  final void Function(String accessToken, String refreshToken)? onTokensChanged;

  /// Called once when refreshing is no longer possible: the session is over and
  /// the app must send the person back to sign in.
  final void Function()? onSessionExpired;

  Future<_RefreshOutcome>? _refreshing;

  /// How long to wait before the next attempt.
  ///
  /// Backs off exponentially (400ms, 800ms, 1.6s) so a server that is waking up
  /// is not hammered with three requests inside a second, and honours
  /// `Retry-After` when the server says how long it needs: a 429 or a 503 that
  /// names five seconds is answered in five seconds, not in 400ms.
  Duration _retryDelay(int attempt, [http.StreamedResponse? response]) {
    final header = response?.headers['retry-after']?.trim();
    if (header != null && header.isNotEmpty) {
      final seconds = int.tryParse(header);
      if (seconds != null && seconds >= 0 && seconds <= 60) {
        return Duration(seconds: seconds);
      }
      final at = DateTime.tryParse(header);
      if (at != null) {
        final wait = at.difference(DateTime.now());
        if (wait > Duration.zero && wait <= const Duration(seconds: 60)) {
          return wait;
        }
      }
    }
    return Duration(milliseconds: 400 * (1 << (attempt - 1)));
  }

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

  Future<Object?> get(String path,
          {Map<String, dynamic>? query,
          bool authenticated = true,
          int? attempts,
          Duration? timeoutOverride}) =>
      _send('GET', path,
          query: query,
          authenticated: authenticated,
          attempts: attempts,
          timeoutOverride: timeoutOverride);

  Future<Object?> post(String path,
          {Object? body,
          Map<String, dynamic>? query,
          bool authenticated = true,
          int? attempts}) =>
      _send('POST', path,
          body: body,
          query: query,
          authenticated: authenticated,
          attempts: attempts);

  Future<Object?> put(String path,
          {Object? body,
          Map<String, dynamic>? query,
          bool authenticated = true}) =>
      _send('PUT', path,
          body: body, query: query, authenticated: authenticated);

  Future<Object?> patch(String path,
          {Object? body, bool authenticated = true}) =>
      _send('PATCH', path, body: body, authenticated: authenticated);

  Future<Object?> delete(String path,
          {Object? body, bool authenticated = true}) =>
      _send('DELETE', path, body: body, authenticated: authenticated);

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool authenticated = true,
    bool isRetry = false,
    int? attempts,
    Duration? timeoutOverride,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (authenticated) {
      // A keystore that cannot be read is not a network failure: the call goes
      // out without a token, the API answers 401, and the session layer handles
      // it. Before this, the exception escaped from here and the boot screen
      // reported it as a missing database file.
      String? token;
      try {
        token = await _tokens.readAccessToken();
      } catch (_) {
        token = null;
      }
      if (token != null && token.isNotEmpty)
        headers['Authorization'] = 'Bearer $token';
    }

    // A read is safe to repeat: a wake-up that timed out, a dropped socket or a
    // 502 from a cold instance is worth one more try before the screen is told
    // there is nothing there.
    final tries = attempts ?? (method == 'GET' ? 3 : 1);
    final deadline = timeoutOverride ?? timeout;
    http.StreamedResponse streamed;
    var attempt = 0;
    while (true) {
      attempt++;
      final request = http.Request(method, _uri(path, query));
      request.headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      try {
        streamed = await _http.send(request).timeout(deadline);
        if (streamed.statusCode >= 500 && attempt < tries) {
          await Future<void>.delayed(_retryDelay(attempt, streamed));
          continue;
        }
        break;
      } on TimeoutException {
        if (attempt < tries) {
          await Future<void>.delayed(_retryDelay(attempt));
          continue;
        }
        throw const AppException('The server took too long to answer.',
            code: 'timeout');
      } catch (_) {
        if (attempt < tries) {
          await Future<void>.delayed(_retryDelay(attempt));
          continue;
        }
        throw const AppException(
            'No connection. Check your internet and try again.',
            code: 'network');
      }
    }

    final response = await http.Response.fromStream(streamed).timeout(deadline);
    final decoded = _decode(response.body);

    if (response.statusCode == 401 && authenticated && !isRetry) {
      switch (await _refreshOnce()) {
        case _RefreshOutcome.renewed:
          return _send(method, path,
              body: body,
              query: query,
              authenticated: authenticated,
              isRetry: true);
        case _RefreshOutcome.refused:
          // The server refused the refresh token itself: that session is over.
          onSessionExpired?.call();
          throw const AppException('Your session ended. Sign in again.',
              code: 'session_expired');
        case _RefreshOutcome.unavailable:
          // The server could not answer - asleep, restarting, or the connection
          // dropped. That says nothing about the session, so the tokens stay and
          // the person is asked to try again instead of being signed out of an
          // account that is still perfectly valid.
          throw const AppException(
              'Could not reach the server. Check your internet and try again.',
              code: 'network');
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
        return decoded['data'];
      }
      return decoded;
    }

    throw _errorFrom(response.statusCode, decoded);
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
      return const AppException('Too many attempts. Try again in a minute.',
          code: 'too_many_requests');
    }
    return AppException('Request failed ($status).', code: 'http_$status');
  }

  Object? _decode(String body) {
    if (body.isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  /// One refresh for the whole app: concurrent callers await the same future.
  Future<_RefreshOutcome> _refreshOnce() {
    final inFlight = _refreshing;
    if (inFlight != null) return inFlight;
    final completer = Completer<_RefreshOutcome>();
    _refreshing = completer.future;
    unawaited(() async {
      var outcome = _RefreshOutcome.unavailable;
      try {
        final refreshToken = await _tokens.readRefreshToken();
        if (refreshToken == null || refreshToken.isEmpty) {
          // There is nothing to refresh with: no session to keep.
          await _tokens.clear();
          outcome = _RefreshOutcome.refused;
          return;
        }
        final response = await _http
            .post(
              _uri('/api/v1/auth/refresh'),
              headers: const {
                'Content-Type': 'application/json',
                'Accept': 'application/json'
              },
              body: jsonEncode({'refresh_token': refreshToken}),
            )
            .timeout(timeout);
        // Only the server refusing this token ends the session. A 5xx, a 429 or
        // a request that never arrived is the server being unavailable, and
        // clearing the pair then is what signed people out of a live account
        // whenever the free instance was asleep or restarting.
        if (response.statusCode == 401 || response.statusCode == 403) {
          await _tokens.clear();
          outcome = _RefreshOutcome.refused;
          return;
        }
        if (response.statusCode != 200) return;
        final decoded = _decode(response.body);
        final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
        if (data is Map<String, dynamic> &&
            data['access_token'] is String &&
            data['refresh_token'] is String) {
          final access = data['access_token'] as String;
          final refresh = data['refresh_token'] as String;
          await _tokens.save(accessToken: access, refreshToken: refresh);
          onTokensChanged?.call(access, refresh);
          outcome = _RefreshOutcome.renewed;
        }
      } catch (_) {
        // A refresh that never got an answer leaves the session as it was.
      } finally {
        completer.complete(outcome);
        _refreshing = null;
      }
    }());
    return completer.future;
  }

  /// A multipart upload: the API takes files as the `file` field. The bearer is
  /// the same one every call uses and the envelope is unwrapped the same way.
  Future<Object?> uploadFile(String path,
      {required List<int> bytes,
      required String filename,
      String? contentType,
      void Function(int sent, int total)? onProgress,
      bool isRetry = false}) async {
    String? token;
    try {
      token = await _tokens.readAccessToken();
    } catch (_) {
      token = null;
    }
    final request = _ProgressMultipartRequest('POST', _uri(path), onProgress: onProgress);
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
    final response = await http.Response.fromStream(
            await _http.send(request).timeout(uploadTimeout))
        .timeout(uploadTimeout);
    final decoded = _decode(response.body);
    // An upload is a call like any other: an access token that expired while
    // the clip was being recorded must refresh and the file must go again,
    // instead of the person losing the recording to a 401. The body is still in
    // memory here, so the retry costs nothing but the second send.
    if (response.statusCode == 401 && !isRetry) {
      if (await _refreshOnce() == _RefreshOutcome.renewed) {
        return uploadFile(path,
            bytes: bytes,
            filename: filename,
            contentType: contentType,
            onProgress: onProgress,
            isRetry: true);
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic> && decoded.containsKey('data'))
        return decoded['data'];
      return decoded;
    }
    throw _errorFrom(response.statusCode, decoded);
  }

  void close() => _http.close();
}


/// A multipart request that reports how much of the body has gone out, so the
/// bubble can show a real percentage instead of a spinner that never moves.
class _ProgressMultipartRequest extends http.MultipartRequest {
  _ProgressMultipartRequest(super.method, super.url, {this.onProgress});

  final void Function(int sent, int total)? onProgress;

  @override
  http.ByteStream finalize() {
    final total = contentLength;
    var sent = 0;
    final report = onProgress;
    final counted = super.finalize().transform(
          StreamTransformer<List<int>, List<int>>.fromHandlers(
            handleData: (data, sink) {
              sent += data.length;
              report?.call(sent, total);
              sink.add(data);
            },
          ),
        );
    return http.ByteStream(counted);
  }
}
