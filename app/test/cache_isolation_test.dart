import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/session/session_holder.dart';

/// Counts calls and answers with whoever is signed in, so a cached answer from
/// the previous account shows up as the wrong person's rows.
class _FakeApi extends ApiClient {
  _FakeApi() : super(tokenStore: InMemoryTokenStore(), baseUrl: 'https://x');

  int calls = 0;

  @override
  Future<Object?> get(String path,
      {Map<String, dynamic>? query,
      bool authenticated = true,
      int? attempts,
      Duration? timeoutOverride}) async {
    calls++;
    return {'owner': SessionHolder.instance.userId, 'path': path};
  }
}

/// The read cache belongs to one account. Signing in as somebody else must not
/// answer from the previous account's rows.
void main() {
  late _FakeApi api;
  late ApiCache cache;
  late CachedApiClient client;

  setUp(() {
    api = _FakeApi();
    cache = ApiCache();
    client = CachedApiClient(api, cache: cache);
    // What ServiceLocator.init does: one place drops the cache on sign out.
    SessionHolder.onSignedOut = cache.clear;
  });

  tearDown(() => SessionHolder.onSignedOut = null);

  test('one account is served from cache', () async {
    SessionHolder.instance.signedIn('user-a');

    final first = await client.get('/api/v1/home');
    final second = await client.get('/api/v1/home');

    expect(api.calls, 1);
    expect((second as Map)['owner'], 'user-a');
    expect(second, first);
  });

  test('a second account never reads the first account\'s rows', () async {
    SessionHolder.instance.signedIn('user-a');
    final a = await client.get('/api/v1/home');

    SessionHolder.instance.signedIn('user-b');
    final b = await client.get('/api/v1/home');

    expect(api.calls, 2, reason: 'b must go to the network, not to a\'s entry');
    expect((a as Map)['owner'], 'user-a');
    expect((b as Map)['owner'], 'user-b');
  });

  test('signing out drops every cached row', () async {
    SessionHolder.instance.signedIn('user-a');
    await client.get('/api/v1/home');
    expect(cache.size, 1);

    SessionHolder.instance.signedOut();

    expect(cache.size, 0);
    await client.get('/api/v1/home');
    expect(api.calls, 2, reason: 'the row is gone, so it is read again');
  });
}
