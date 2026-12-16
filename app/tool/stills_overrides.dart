// The catalogue's stills are webp on the API and this renderer does not decode
// webp, so a capture serves the same pictures from png copies on disk. Shared by
// every capture that draws a catalogue row.
import 'dart:async';
import 'dart:io';

/// Serves the catalogue's stills from png copies on disk: they are webp on the
/// API, and this renderer does not decode webp. The bytes are the same pictures
/// the phone draws, so the capture shows what he will see.
class StillsClient implements HttpClient {
  StillsClient(this.files);
  final Map<String, String> files;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    // Keyed on the upload id, the last path segment: the app builds the still's
    // URL from its own base, which is the live host, not the one under test.
    final path = files[url.pathSegments.isEmpty ? '' : url.pathSegments.last];
    if (path == null) return _Missing();
    return _StillRequest(File(path).readAsBytesSync());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class StillsOverrides extends HttpOverrides {
  StillsOverrides(this.client);
  final HttpClient client;

  @override
  HttpClient createHttpClient(SecurityContext? context) => client;
}

class _Missing implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _StillResponse(const []);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StillRequest implements HttpClientRequest {
  _StillRequest(this.bytes);
  final List<int> bytes;
  @override
  Future<HttpClientResponse> close() async => _StillResponse(bytes);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StillResponse extends Stream<List<int>> implements HttpClientResponse {
  _StillResponse(this.bytes);
  final List<int> bytes;

  @override
  int get statusCode => bytes.isEmpty ? 404 : 200;

  @override
  int get contentLength => bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(bytes)
          .listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
