import 'dart:io';

import 'package:fit_club_coach/core/network/certificate_pinning.dart';

/// Proves the pinned client on a real connection: the API answers, and a host
/// whose certificate is not pinned is refused.
Future<void> main() async {
  final client = createApiHttpClient(enforce: true);
  try {
    final response = await client.get(
        Uri.parse('https://fitclub-api-9nnt.onrender.com/health'));
    stdout.writeln('api: ${response.statusCode}');
  } catch (error) {
    stdout.writeln('api: refused -> $error');
  }

  try {
    final response = await client.get(Uri.parse('https://example.com/'));
    stdout.writeln('other host: ${response.statusCode} (should not happen)');
  } on CertificatePinningException catch (error) {
    stdout.writeln('other host: refused, pin was ${error.pin}');
  } catch (error) {
    stdout.writeln('other host: refused -> $error');
  } finally {
    client.close();
  }
}
