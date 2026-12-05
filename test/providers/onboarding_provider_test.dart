import 'package:flick/providers/onboarding_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'saved completion is restored without forcing onboarding again',
    () async {
      SharedPreferences.setMockInitialValues({'onboarding_completed': true});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(onboardingCompletedProvider);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(onboardingCompletedProvider), isTrue);
    },
  );

  test(
    'late preference loading cannot overwrite an explicit completion',
    () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(onboardingCompletedProvider.notifier).complete();
      await Future<void>.delayed(Duration.zero);
      expect(container.read(onboardingCompletedProvider), isTrue);
      expect(
        (await SharedPreferences.getInstance()).getBool('onboarding_completed'),
        isTrue,
      );
    },
  );

  test('late preference loading cannot overwrite an explicit reset', () async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(onboardingCompletedProvider.notifier).reset();
    await Future<void>.delayed(Duration.zero);
    expect(container.read(onboardingCompletedProvider), isFalse);
  });
}
