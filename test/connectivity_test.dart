import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:mbk_parent_portal/utils/connectivity_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ConnectivityManager', () {
    late ConnectivityManager manager;

    setUp(() {
      // Stub the connectivity platform channel so it doesn't crash headless.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'),
        (MethodCall methodCall) async {
          if (methodCall.method == 'check') {
            return ['wifi']; // Simulate online
          }
          return null;
        },
      );

      manager = ConnectivityManager();
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity'),
        null,
      );
      manager.dispose();
    });

    test('initializes without error', () {
      expect(() => manager.initialize(), returnsNormally);
    });

    test('checkNow returns a boolean', () async {
      final result = await manager.checkNow();
      expect(result, isA<bool>());
    });

    test('isOnline defaults to true', () {
      expect(manager.isOnline, true);
    });

    test('onConnectivityChanged is a broadcast stream', () {
      manager.initialize();
      expect(manager.onConnectivityChanged, isA<Stream<bool>>());
    });
  });
}
