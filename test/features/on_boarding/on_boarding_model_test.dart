import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/core/storage/storage_keys.dart';
import 'package:accounting_software/app/features/on_boarding/presentation/cubit/on_boarding_cubit.dart';
import 'package:accounting_software/app/features/on_boarding/presentation/cubit/on_boarding_effect.dart';
import 'package:accounting_software/app/features/on_boarding/presentation/model/on_boarding_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/memory_storage.dart';

void main() {
  test('onboarding slides keep their localized keys and assets in order', () {
    expect(onboardingData.map((slide) => slide.title.key), [
      'onboarding.title1',
      'onboarding.title2',
      'onboarding.title3',
    ]);
    expect(onboardingData.map((slide) => slide.description.key), [
      'onboarding.subTitle1',
      'onboarding.subTitle2',
      'onboarding.subTitle3',
    ]);
    expect(onboardingData.map((slide) => slide.image), [
      'assets/images/on_boarding_images/sammy-line-searching.gif',
      'assets/images/on_boarding_images/sammy-line-shopping.gif',
      'assets/images/on_boarding_images/sammy-line-delivery.gif',
    ]);
  });

  group('onboarding page navigation', () {
    late MemoryStorage storage;
    late OnBoardingCubit cubit;
    late List<OnBoardingEffect> effects;

    setUp(() {
      storage = MemoryStorage();
      cubit = OnBoardingCubit(
        settingsManager: AppSettingsManager(storage: storage),
      );
      effects = [];
      cubit.effectStream.listen(effects.add);
    });
    tearDown(() => cubit.close());

    test('Next advances through slides before completing', () async {
      expect(cubit.state.currentIndexPage, 0);
      cubit.nextPage();
      expect(cubit.state.currentIndexPage, 1);
      cubit.nextPage();
      expect(cubit.state.currentIndexPage, 2);
      await Future<void>.delayed(Duration.zero);
      expect(storage.values, isEmpty);
      expect(effects, isEmpty);

      cubit.nextPage();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.currentIndexPage, 2);
      expect(storage.values, {StorageKeys.onboardingKey: true});
      expect(effects, hasLength(1));
      expect(effects.single, isA<NavigateToHome>());
    });

    test('Skip goes to the last slide without completing', () async {
      cubit.changePage(1);
      cubit.skipOnboarding();
      expect(cubit.state.currentIndexPage, 2);
      await Future<void>.delayed(Duration.zero);
      expect(storage.values, isEmpty);
      expect(effects, isEmpty);

      cubit.nextPage();
      await Future<void>.delayed(Duration.zero);
      expect(storage.values, {StorageKeys.onboardingKey: true});
      expect(effects, hasLength(1));
      expect(effects.single, isA<NavigateToHome>());
    });
  });
}
