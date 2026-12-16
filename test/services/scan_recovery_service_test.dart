import 'package:flick/services/scan_recovery_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('round-trips an interrupted scan checkpoint', () async {
    final service = ScanRecoveryService();
    final checkpoint = ScanRecoveryCheckpoint(
      mode: 'full',
      startedAt: DateTime.utc(2026, 12, 16, 10, 30),
      availableTracks: 420,
      foldersCompleted: 1,
      foldersTotal: 3,
      lastFolder: 'Music',
    );

    await service.save(checkpoint);
    final loaded = await service.load();

    expect(loaded, isNotNull);
    expect(loaded!.isFullScan, isTrue);
    expect(loaded.startedAt, checkpoint.startedAt);
    expect(loaded.availableTracks, 420);
    expect(loaded.foldersCompleted, 1);
    expect(loaded.foldersTotal, 3);
    expect(loaded.lastFolder, 'Music');
  });

  test('discards malformed checkpoints', () async {
    SharedPreferences.setMockInitialValues({
      ScanRecoveryService.checkpointKey: '{"mode":"odd"}',
    });
    final service = ScanRecoveryService();

    expect(await service.load(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ScanRecoveryService.checkpointKey), isNull);
  });

  test('clear removes the checkpoint', () async {
    final service = ScanRecoveryService();
    await service.save(
      ScanRecoveryCheckpoint(
        mode: 'quick',
        startedAt: DateTime.utc(2026, 12, 16),
      ),
    );
    await service.clear();

    expect(await service.load(), isNull);
  });
}
