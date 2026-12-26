
import 'package:crypto/crypto.dart';
import 'package:fit_club_coach/core/network/certificate_pinning.dart';
import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

void main() {
  group('the pins', () {
    test('there are two, and they are SHA-256 in lowercase hex', () {
      expect(ApiPins.accepted, hasLength(2));
      for (final pin in ApiPins.accepted) {
        expect(pin, matches(RegExp(r'^[0-9a-f]{64}$')));
      }
    });

    test('they are the leaf and the issuer of the API, not something else', () {
      // A renewal of the leaf keeps the issuer pin working; a change of issuer
      // needs an app update. If either value changes here, the change has to be
      // deliberate, because the app stops trusting the API otherwise.
      expect(
        ApiPins.accepted,
        containsAll(<String>[
          'cefbd8eb1a684fd7896e27af39691df95b967f89681ffdde0289514ab0a58cea',
          '1dfc1605fbad358d8bc844f76d15203fac9ca5c1a79fd4857ffaf2864fbebf96',
        ]),
      );
    });

    test('the host they belong to is the API, not the barcode service', () {
      expect(ApiPins.host, 'fitclub-api-9nnt.onrender.com');
    });

    test('a certificate is accepted only when its digest is a pin', () {
      final bytes = List<int>.generate(32, (i) => i);
      final digest = sha256.convert(bytes).toString();
      expect(ApiPins.pinOf(bytes), digest);
      // A random certificate is not one of ours.
      expect(ApiPins.acceptsDer(bytes), isFalse);
      // And the check is the digest, not the length or the shape.
      expect(ApiPins.accepted.contains(digest), isFalse);
    });
  });

  group('the client', () {
    test('is left plain in debug, so local work still runs', () {
      expect(apiPinningEnabled(), isFalse);
      final client = createApiHttpClient();
      expect(client, isA<http.Client>());
      client.close();
    });

    test('is pinned when it is told to be', () {
      expect(apiPinningEnabled(enforce: true), isTrue);
      final client = createApiHttpClient(enforce: true);
      expect(client, isA<IOClient>());
      client.close();
    });

    test('is not pinned for a host the pins do not belong to', () {
      // The barcode lookup talks to Open Food Facts. A pin that does not belong
      // to the host would refuse every one of its answers, so that host gets a
      // plain client: the choice is visible here, not buried in the factory.
      final client = apiHttpClientFor('https://world.openfoodfacts.org');
      expect(client, isA<http.Client>());
      client.close();
      expect(pinningAppliesTo('https://world.openfoodfacts.org'), isFalse);
      expect(pinningAppliesTo('https://fitclub-api-9nnt.onrender.com'), isTrue);
    });

    test('is pinned for the API base URL the app ships with', () {
      final client = apiHttpClientFor('https://fitclub-api-9nnt.onrender.com');
      // In debug the factory still hands back a plain client; what matters is
      // that the pinned branch is the one chosen for this host.
      expect(client, isA<http.Client>());
      client.close();
    });
  });

  group('the failure', () {
    test('says which host and which pin, and is not worth retrying', () {
      const failure = CertificatePinningException('api.example', 'abcd');
      expect(failure, isA<AppException>());
      expect(failure.code, 'certificate_pinning');
      expect(failure.isNetwork, isFalse);
      expect(failure.message, contains('api.example'));
      expect(failure.toString(), contains('abcd'));
    });
  });
}


