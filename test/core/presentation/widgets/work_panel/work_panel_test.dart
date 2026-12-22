import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_host.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import '../../../../helpers/localized_app.dart';

void main() {
  test('dirty requests cannot be replaced or closed without confirmation', () {
    final controller = WorkPanelController<String>();
    addTearDown(controller.dispose);
    expect(controller.open('cost', 7, 'all', WorkPanelMode.action), isTrue);
    controller.setDirty(true);
    expect(controller.open('price', 7, 'all', WorkPanelMode.action), isFalse);
    expect(controller.requestClose(), isFalse);
    expect(controller.confirmingClose, isTrue);
    controller.keepEditing();
    expect(controller.dirty, isTrue);
    controller.close();
    expect(controller.request, isNull);
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('WorkPanel $width $direction dark=$dark', (tester) async {
          final locale = Locale(direction == TextDirection.rtl ? 'ar' : 'en');
          useTranslations(locale);
          setScreenSize(tester, Size(width, 900));
          final controller = WorkPanelController<String>();
          addTearDown(controller.dispose);
          controller.open('cost', 7, 'all', WorkPanelMode.action);
          const contentKey = ValueKey('content');
          const panelKey = ValueKey('panel');
          await tester.pumpWidget(
            buildTestApp(
              locale: locale,
              direction: direction,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(
                body: WorkPanelHost(
                  content: const SizedBox(height: 200, key: contentKey),
                  controller: controller,
                  panel: WorkPanelShell(
                    key: panelKey,
                    title: WorkPanelKeys.execute,
                    identity: const Text('Model'),
                    scope: const Text('Scope'),
                    body: const Text('Body'),
                    impact: const Text('Impact'),
                    controller: controller,
                    saveMode: WorkPanelSaveMode.immediate,
                    onClose: () {},
                    onExecute: () {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byKey(panelKey), findsOneWidget);
          final panelRect = tester.getRect(find.byKey(panelKey));
          if (find.byKey(contentKey).evaluate().isNotEmpty) {
            expect(
              panelRect.overlaps(tester.getRect(find.byKey(contentKey))),
              isFalse,
            );
          }
          setScreenSize(tester, Size(width, 1000));
          await tester.pumpAndSettle();
          expect(tester.getRect(find.byKey(panelKey)).height, panelRect.height);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
