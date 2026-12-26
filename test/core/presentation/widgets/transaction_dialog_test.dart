import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import '../../../helpers/localized_app.dart';

void main() {
  for (final width in [360.0, 1200.0]) {
    testWidgets(
      'transaction summary and secondary action are fixed at $width',
      (tester) async {
        useTranslations(const Locale('en'));
        setScreenSize(tester, Size(width, 800));
        Object? saved;
        await tester.pumpWidget(
          buildTestApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    saved = await showTransactionDialog<Object>(
                      context,
                      (_) => EntityEditor(
                        config: EntityEditorConfig(
                          titleKey: CommonKeys.confirm,
                          isDirty: () => true,
                          onSave: () async =>
                              const EntityEditorSuccess('primary'),
                          secondaryAction: EntityEditorSecondaryAction(
                            labelKey: CommonKeys.save,
                            submit: () async =>
                                const EntityEditorSuccess('secondary'),
                          ),
                          saveLabelKey: CommonKeys.confirm,
                          footerSummary: const Text('Fixed summary'),
                          builder: (_, _) => const SizedBox(
                            height: 1000,
                            child: Text('Form body'),
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open operation'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open operation'));
        await tester.pumpAndSettle();
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        final footer = find.text('Fixed summary');
        final before = tester.getTopLeft(footer);
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -250),
        );
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(footer), before);
        expect(
          find.byType(BottomSheet),
          width == 360 ? findsOneWidget : findsNothing,
        );
        await tester.tap(find.text(CommonKeys.save.en));
        await tester.pumpAndSettle();
        expect(saved, 'secondary');
      },
    );
  }
}
