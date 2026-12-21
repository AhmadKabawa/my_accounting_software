import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/wizard_scaffold/wizard_scaffold.dart';

import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  for (final width in [360.0, 800.0, 1440.0]) {
    for (final direction in TextDirection.values) {
      testWidgets('page templates at $width $direction', (tester) async {
        setScreenSize(tester, Size(width, 900));
        Future<void> render(Widget page) async {
          await tester.pumpWidget(
            buildTestApp(direction: direction, home: Scaffold(body: page)),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
        const sections = [
          AppPageSection(titleKey: CommonKeys.save, children: [Text('Content')]),
        ];
        for (final state in AppPageState.values) {
          await render(DetailPageTemplate(
            titleKey: TemplateKeys.save, sections: sections, state: state,
            breadcrumb: const Text('Trail'),
          ));
          expect(find.text('Trail'), findsOneWidget);
          if (state == AppPageState.content) {
            final card = find.byType(AppCard);
            expect(tester.getSize(card).width, lessThanOrEqualTo(
              AppComponentSize.detailContentWidth.of(tester.element(card)),
            ));
            expect(tester.getCenter(card).dx, closeTo(width / 2, 0.01));
          }
          await render(SettingsPageTemplate(
            titleKey: TemplateKeys.save, sections: sections, state: state,
          ));
          if (state == AppPageState.content) {
            final card = find.byType(AppCard);
            expect(tester.getSize(card).width, lessThanOrEqualTo(
              AppComponentSize.settingsContentWidth.of(tester.element(card)),
            ));
            expect(tester.getCenter(card).dx, closeTo(width / 2, 0.01));
          }
          await render(DashboardTemplate(
            titleKey: TemplateKeys.save, cards: const [Text('Card')], state: state,
          ));
        }
        var index = 0;
        var valid = false;
        var finishes = 0;
        await render(StatefulBuilder(builder: (context, setState) {
          return WizardScaffold(
            titleKey: TemplateKeys.save,
            steps: const [
              AppStep(label: CommonKeys.save),
              AppStep(label: CommonKeys.confirm),
            ],
            currentIndex: index,
            onStepChanged: (i) => setState(() => index = i),
            validateStep: (_) async => valid,
            onFinish: () async { finishes++; },
            backLabelKey: CommonKeys.retry,
            nextLabelKey: CommonKeys.save,
            finishLabelKey: CommonKeys.confirm,
            stepBuilder: (_, i) => Text('Step $i'),
          );
        }));
        final next = find.byWidgetPredicate(
          (w) => w is AppButton && w.labelKey == CommonKeys.save,
        );
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(index, 0);
        valid = true;
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(index, 1);
        await tester.tap(find.byWidgetPredicate(
          (w) => w is AppButton && w.labelKey == CommonKeys.confirm,
        ));
        await tester.pumpAndSettle();
        expect(finishes, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
