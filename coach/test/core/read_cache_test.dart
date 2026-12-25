import 'package:fit_club_coach/core/data/read_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a second read inside the window does not run the load again', () async {
    final cache = ReadCache(ttl: const Duration(seconds: 30));
    var loads = 0;

    Future<int> read() => cache.read('clients', () async {
          loads++;
          return 42;
        });

    expect(await read(), 42);
    expect(await read(), 42);
    expect(loads, 1);
  });

  test('a read after the window runs again', () async {
    final cache = ReadCache(ttl: Duration.zero);
    var loads = 0;

    Future<int> read() => cache.read('clients', () async {
          loads++;
          return loads;
        });

    await read();
    await read();

    expect(loads, 2);
  });

  test('two callers at the same time share one load', () async {
    final cache = ReadCache();
    var loads = 0;

    Future<int> load() async {
      loads++;
      await Future<void>.delayed(const Duration(milliseconds: 10));
      return 7;
    }

    final answers = await Future.wait([
      cache.read('client:c1', load),
      cache.read('client:c1', load),
    ]);

    expect(answers, [7, 7]);
    expect(loads, 1);
  });

  test('a write forgets the key it changed, and only that key', () async {
    final cache = ReadCache();
    var loads = 0;

    Future<String> read(String key) => cache.read(key, () async {
          loads++;
          return key;
        });

    await read('client:c1');
    await read('client:c2');
    cache.invalidate('client:c1');

    await read('client:c1');
    await read('client:c2');

    expect(loads, 3, reason: 'c2 was still good');
    expect(cache.size, 2);
  });

  test('a write forgets a family of reads', () async {
    final cache = ReadCache();
    var loads = 0;

    Future<String> read(String key) => cache.read(key, () async {
          loads++;
          return key;
        });

    await read('thread:c1:page1');
    await read('thread:c1:page2');
    await read('conversations');
    cache.invalidatePrefix('thread:c1:');

    await read('thread:c1:page1');
    await read('conversations');

    expect(loads, 4, reason: 'the thread pages were forgotten, the inbox was not');
  });

  test('a failed read is not kept', () async {
    final cache = ReadCache();
    var loads = 0;

    Future<String> read() => cache.read('roster', () async {
          loads++;
          if (loads == 1) throw StateError('no connection');
          return 'ok';
        });

    await expectLater(read(), throwsStateError);
    expect(await read(), 'ok');
    expect(loads, 2);
  });
}
