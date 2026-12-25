import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/cubit/locale_cubit.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/cubit/theme_cubit.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/system_settings/presentation/widgets/appearance_section.dart';

import '../../helpers/screen_matrix.dart';

class _Settings extends Fake implements AppSettingsManager {
  ThemeMode? saved;

  @override
  Future<void> setThemeMode(ThemeMode mode) async => saved = mode;
}

void main() {
  testWidgets('choosing a theme saves it, at supported widths', (tester) async {
    for (final width in [360.0, 1200.0]) {
      final settings = _Settings();
      final theme = ThemeCubit(appSettingsManager: settings);
      final locale = LocaleCubit(appSettingsManager: settings);
      addTearDown(theme.close);
      addTearDown(locale.close);

      await pumpScreenMatrix(
        tester,
        width: width,
        direction: TextDirection.rtl,
        dark: false,
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: theme),
            BlocProvider.value(value: locale),
          ],
          child: const Scaffold(body: AppearanceSection()),
        ),
      );
      final buttons = find.byType(SegmentedButton<ThemeMode>);
      tester.widget<SegmentedButton<ThemeMode>>(buttons).onSelectionChanged!({
        ThemeMode.dark,
      });
      await tester.pumpAndSettle();

      expect(settings.saved, ThemeMode.dark);
      expect(theme.state.themeMode, ThemeMode.dark);
    }
  });
}
