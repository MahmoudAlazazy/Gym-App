import 'dart:typed_data';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/mime_type.dart';
import 'avatar_supabase_gateway.dart';

/// The profile photo through the FIT CLUB API.
///
/// Two calls, in this order: the bytes go to the upload endpoint, then the
/// profile is pointed at the returned URL. The URL is what the app stores and
/// shows, so a replaced photo is a new URL and cannot be served from a cache.
class ApiAvatarGateway implements AvatarSupabaseGateway {
  const ApiAvatarGateway(this._api);

  final ApiClient _api;

  @override
  Future<String> upload(
      {required Uint8List bytes, required String extension}) async {
    final uploaded = await _api.uploadFile('/api/v1/uploads',
        bytes: bytes,
        filename: 'avatar.$extension',
        contentType: mimeForExtension(extension));
    final url =
        uploaded is Map<String, dynamic> ? uploaded['url'] as String? : null;
    if (url == null) throw StateError('the upload returned no URL');
    await _api.patch('/api/v1/auth/me', body: {'avatar_url': url});
    return url;
  }
}
