import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mbk_parent_portal/cache/hive_cache.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('HiveCache offline layer', () {
    late HiveCache cache;

    setUp(() async {
      cache = HiveCache();
      await cache.initialize();
      await cache.clear();
    });

    testWidgets('stores and retrieves data', (tester) async {
      await cache.put('test_key', {'name': 'Alice', 'age': 30});
      final result = cache.get('test_key');

      expect(result, isNotNull);
      expect(result['name'], 'Alice');
      expect(result['age'], 30);
    });

    testWidgets('returns null for missing key', (tester) async {
      final result = cache.get('nonexistent');
      expect(result, isNull);
    });

    testWidgets('expires data after TTL', (tester) async {
      await cache.put(
        'expiring',
        'value',
        ttl: const Duration(milliseconds: 100),
      );

      // Immediately should exist
      expect(cache.get('expiring'), 'value');

      // Wait for expiry
      await Future.delayed(const Duration(milliseconds: 150));
      expect(cache.get('expiring'), isNull);
    });

    testWidgets('deletes specific key', (tester) async {
      await cache.put('delete_me', 'value');
      expect(cache.get('delete_me'), 'value');

      await cache.delete('delete_me');
      expect(cache.get('delete_me'), isNull);
    });

    testWidgets('clear removes all entries', (tester) async {
      await cache.put('a', 1);
      await cache.put('b', 2);
      expect(cache.get('a'), 1);
      expect(cache.get('b'), 2);

      await cache.clear();
      expect(cache.get('a'), isNull);
      expect(cache.get('b'), isNull);
    });
  });
}
