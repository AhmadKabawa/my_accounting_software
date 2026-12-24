import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import '../../../helpers/localized_app.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('work surface outline is symmetric in $direction', (tester) async {
      useTranslations(const Locale('en'));
      for (final outline in [false, true]) {
        await tester.pumpWidget(buildTestApp(
          direction: direction,
          theme: AppTheme.light(),
          home: Scaffold(
            body: AppDetailsPanel(
              titleKey: CommonKeys.cancel,
              closeLabelKey: WorkPanelKeys.close,
              onClose: () {},
              outline: outline,
              child: const SizedBox.shrink(),
            ),
          ),
        ));
        // The first bordered container is the panel surface itself; its
        // close control may also own a decoration.
        final border = tester.widget<Container>(find.descendant(
          of: find.byType(AppDetailsPanel),
          matching: find.byWidgetPredicate(
            (widget) => widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).border != null,
          ),
        ).first).decoration! as BoxDecoration;
        if (outline) {
          expect(border.border, isA<Border>());
          expect((border.border! as Border).isUniform, isTrue);
        } else {
          expect(border.border, isA<BorderDirectional>());
        }
        expect(tester.takeException(), isNull);
      }
    });
  }
}
