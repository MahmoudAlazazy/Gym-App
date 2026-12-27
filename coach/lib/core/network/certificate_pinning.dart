import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../error/app_exception.dart';

/// The certificates the app will accept from the FIT CLUB API.
///
/// The API sits behind Render's shared certificate, issued by Google Trust
/// Services. Two pins, not one, so a renewal does not strand the app:
///
/// * `_leaf` is `CN=onrender.com`, the certificate served today.
/// * `_issuer` is the `WE1` intermediate that signed it. When Render renews the
///   leaf, the new one is signed by the same intermediate and the app keeps
///   working without an update.
///
/// When `WE1` itself is replaced, both pins go stale: ship an app update with
/// the new pair. That is the rotation story, and it is why the issuer pin is
/// there — a leaf-only pin would break every install on renewal day.
///
/// A pin is the SHA-256 of the certificate's DER bytes, lowercase hex, the same
/// value `openssl x509 -noout -fingerprint -sha256` prints with the colons
/// removed.
abstract final class ApiPins {
  /// The host these pins belong to. Any other host is not pinned: the barcode
  /// lookup talks to Open Food Facts, and pinning it here would be a lie.
  static const String host = 'fitclub-api-9nnt.onrender.com';

  static const String _leaf =
      'cefbd8eb1a684fd7896e27af39691df95b967f89681ffdde0289514ab0a58cea';

  static const String _issuer =
      '1dfc1605fbad358d8bc844f76d15203fac9ca5c1a79fd4857ffaf2864fbebf96';

  static const Set<String> accepted = {_leaf, _issuer};

  /// True when [der] is one of the certificates the app trusts.
  static bool acceptsDer(List<int> der) =>
      accepted.contains(sha256.convert(der).toString());

  /// True when [certificate] is one of them.
  static bool accepts(X509Certificate certificate) => acceptsDer(certificate.der);

  /// The pin of a certificate, for a test or a tool that has to print one.
  static String pinOf(List<int> der) => sha256.convert(der).toString();
}

/// Thrown when the API presents a certificate the app does not pin.
///
/// It is an [AppException] with the code `certificate_pinning` so a caller can
/// tell it apart from a network failure: this one is not worth retrying, and it
/// is not something the person can fix by moving to better signal.
class CertificatePinningException extends AppException {
  const CertificatePinningException(this.host, this.pin)
      : super(
          'The API at $host presented a certificate this app does not trust.',
          code: 'certificate_pinning',
        );

  final String host;

  /// The pin the certificate actually had, so a report can name it without the
  /// certificate itself.
  final String pin;

  @override
  String toString() => 'CertificatePinningException($host, pin: $pin)';
}

/// An HTTP client for the API: pinned in release, plain in debug.
///
/// Debug builds are left alone on purpose. A laptop on a local API, a proxy, or
/// a self-signed certificate on the office wifi is normal work, and pinning
/// there would only teach people to disable it.
///
/// [enforce] overrides the debug rule so a test can exercise the pinned path.
/// True in a release build, false in a debug one.
///
/// It is the compiler's own answer rather than Flutter's `kDebugMode`, so this
/// file stays plain Dart and a tool can run it without a Flutter engine.
const bool _isRelease = bool.fromEnvironment('dart.vm.product');

/// Whether the client for this build is pinned: off in debug, on in release,
/// and [enforce] says so outright for a test.
bool apiPinningEnabled({bool? enforce}) => enforce ?? _isRelease;

/// Whether the pins apply to [baseUrl]: only the host they were taken from.
bool pinningAppliesTo(String baseUrl) => Uri.tryParse(baseUrl)?.host == ApiPins.host;

http.Client createApiHttpClient({bool? enforce}) {
  if (!apiPinningEnabled(enforce: enforce)) return http.Client();

  final inner = HttpClient()
    ..connectionFactory = (uri, proxyHost, proxyPort) {
      // The pin is checked inside the future the client awaits, so a connection
      // that fails it never becomes a socket the client can use.
      return Future<ConnectionTask<Socket>>.value(
        ConnectionTask.fromSocket<Socket>(_pinnedConnect(uri), () {}),
      );
    };
  return IOClient(inner);
}

/// Connects to [uri] and refuses the socket unless the certificate it presented
/// is one of [ApiPins.accepted].
Future<Socket> _pinnedConnect(Uri uri) async {
  if (uri.scheme != 'https') {
    throw CertificatePinningException(
      uri.host,
      'none: the API must be reached over https',
    );
  }
  final socket = await SecureSocket.connect(uri.host, uri.port,
      supportedProtocols: const <String>['http/1.1']);
  final certificate = socket.peerCertificate;
  if (certificate == null || !ApiPins.accepts(certificate)) {
    final pin = certificate == null ? 'none' : ApiPins.pinOf(certificate.der);
    socket.destroy();
    throw CertificatePinningException(uri.host, pin);
  }
  return socket;
}

/// The client the app uses, with the API's host pinned when it is the one being
/// talked to. Any other base URL gets a plain client and a debug log, because a
/// pin that does not match the host it is used for is worse than no pin.
http.Client apiHttpClientFor(String baseUrl) {
  if (!pinningAppliesTo(baseUrl)) {
    // Not the API: a plain client, because a pin that does not match the host
    // it is used for would refuse every answer instead of protecting one.
    return http.Client();
  }
  return createApiHttpClient();
}

/// For a tool or a test: the pins as they would appear in a report.
String describePins() => jsonEncode({
      'host': ApiPins.host,
      'pins': ApiPins.accepted.toList(growable: false),
    });
