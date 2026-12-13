import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flick/services/experimental_dsd_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ExperimentalDsdService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('acknowledgments are per resolution', () async {
      final service = ExperimentalDsdService();

      expect(await service.isAcknowledged('DSD1024'), isFalse);
      expect(await service.isAcknowledged('DSD2048'), isFalse);

      await service.acknowledge('DSD1024');

      expect(await service.isAcknowledged('DSD1024'), isTrue);
      expect(await service.isAcknowledged('DSD2048'), isFalse);
    });

    test('reset restores the first-play warning', () async {
      final service = ExperimentalDsdService();

      await service.acknowledge('DSD2048');
      await service.reset('DSD2048');

      expect(await service.isAcknowledged('DSD2048'), isFalse);
    });

    test('acknowledgments survive a new service instance', () async {
      await ExperimentalDsdService().acknowledge('DSD1024');

      expect(await ExperimentalDsdService().isAcknowledged('DSD1024'), isTrue);
    });
  });
}
