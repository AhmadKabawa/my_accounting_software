import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_action_bar.dart';

import '../../../helpers/localized_app.dart';

Finder get _save => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == CommonKeys.save,
);
Finder get _cancel => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == CommonKeys.cancel,
);

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('page success continuation receives the saved result once', (tester) async {
    final results = <Object?>[];
    await tester.pumpWidget(buildTestApp(home: Scaffold(body: EntityEditor(
      config: EntityEditorConfig(
        titleKey: CommonKeys.save,
        presentation: EntityEditorPresentation.page,
        isDirty: () => true,
        onSave: () async => const EntityEditorSuccess(7),
        onSuccess: results.add,
        builder: (_, _) => const SizedBox.shrink(),
      ),
    ))));
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(results, [7]);
    expect(tester.widget<AppButton>(_save).onPressed, isNull);
  });

  testWidgets('page cancel destination works without a previous route', (tester) async {
    var cancelled = 0;
    await tester.pumpWidget(buildTestApp(home: Scaffold(body: EntityEditor(
      config: EntityEditorConfig(
        titleKey: CommonKeys.save,
        presentation: EntityEditorPresentation.page,
        isDirty: () => false,
        onSave: () async => const EntityEditorSuccess(),
        onPageCancel: () => cancelled++,
        builder: (_, _) => const SizedBox.shrink(),
      ),
    ))));
    await tester.tap(_cancel);
    await tester.pumpAndSettle();
    expect(cancelled, 1);
  });

  for (final width in [360.0, 800.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      testWidgets('page editor states at $width $direction', (tester) async {
        setScreenSize(tester, Size(width, 800));
        Future<void> render(AppPageState state, {bool canSave = true}) async {
          await tester.pumpWidget(
            buildTestApp(
              direction: direction,
              home: Scaffold(
                body: EntityEditor(
                  config: EntityEditorConfig(
                    titleKey: CommonKeys.save,
                    presentation: EntityEditorPresentation.page,
                    state: state,
                    loadError: CommonKeys.unknownError,
                    onRetry: () {},
                    canSave: canSave,
                    isDirty: () => false,
                    onSave: () async => const EntityEditorSuccess(),
                    builder: (_, scope) => FormFieldRow(
                      children: [
                        TextFormField(enabled: !scope.busy),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
        }

        for (final state in [
          AppPageState.loading,
          AppPageState.error,
          AppPageState.empty,
        ]) {
          await render(state);
          expect(tester.widget<AppButton>(_save).onPressed, isNull);
          expect(find.byType(TextFormField), findsNothing);
          expect(tester.takeException(), isNull);
        }
        await render(AppPageState.content, canSave: false);
        expect(tester.widget<AppButton>(_save).onPressed, isNull);
        expect(tester.widget<TextFormField>(find.byType(TextFormField)).enabled,
            isFalse);
        await render(AppPageState.content);
        expect(tester.widget<AppButton>(_save).onPressed, isNotNull);
        expect(find.byType(FormActionBar), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('dialog editor states at $width $direction', (tester) async {
        setScreenSize(tester, Size(width, 800));
        final model = ValueNotifier((AppPageState.content, true));
        await tester.pumpWidget(
          buildTestApp(
            direction: direction,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showAppFormDialog<bool>(
                    context,
                    (_) => ValueListenableBuilder(
                      valueListenable: model,
                      builder: (_, value, _) => EntityEditor(
                        config: EntityEditorConfig(
                          titleKey: CommonKeys.save,
                          state: value.$1,
                          loadError: CommonKeys.unknownError,
                          canSave: value.$2,
                          onRetry: () {},
                          isDirty: () => false,
                          onSave: () async => const EntityEditorSuccess(),
                          builder: (_, scope) => FormFieldRow(
                            children: [
                              TextFormField(enabled: !scope.busy),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(find.byType(FormActionBar), findsOneWidget);
        for (final state in [
          AppPageState.loading,
          AppPageState.error,
          AppPageState.empty,
        ]) {
          model.value = (state, true);
          // The loading indicator can animate indefinitely.
          await tester.pump();
          expect(tester.widget<AppButton>(_save).onPressed, isNull);
          expect(find.byType(TextFormField), findsNothing);
          expect(tester.takeException(), isNull);
        }
        model.value = (AppPageState.content, false);
        await tester.pump();
        expect(tester.widget<AppButton>(_save).onPressed, isNull);
        expect(
          tester.widget<TextFormField>(find.byType(TextFormField)).enabled,
          isFalse,
        );
        model.value = (AppPageState.content, true);
        await tester.pump();
        expect(tester.widget<AppButton>(_save).onPressed, isNotNull);
        expect(tester.takeException(), isNull);
        await tester.tap(_cancel);
        await tester.pumpAndSettle();
        expect(find.byType(EntityEditor), findsNothing);
        model.dispose();
      });
    }
  }

  for (final presentation in EntityEditorPresentation.values) {
    testWidgets('validation, dirty guard, busy and failure: $presentation', (
      tester,
    ) async {
      setScreenSize(tester, const Size(900, 800));
      var dirty = false;
      var saves = 0;
      var next = Completer<EntityEditorOutcome>();
      Object? result;
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  Widget editor() => EntityEditor(
                    config: EntityEditorConfig(
                      presentation: presentation,
                      titleKey: CommonKeys.save,
                      isDirty: () => dirty,
                      onSave: () {
                        saves++;
                        return next.future;
                      },
                      builder: (_, scope) => TextFormField(
                        enabled: !scope.busy,
                        onChanged: (_) {
                          dirty = true;
                          scope.clearFailure();
                          scope.changed();
                        },
                        validator: (value) => value == null || value.isEmpty
                            ? 'Required'
                            : scope.fieldErrorFor('name')?.en,
                      ),
                    ),
                  );
                  result = presentation == EntityEditorPresentation.dialog
                      ? await showAppFormDialog<int>(context, (_) => editor())
                      : await Navigator.of(context).push<int>(
                          MaterialPageRoute(
                            builder: (_) => Scaffold(body: editor()),
                          ),
                        );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(saves, 0);
      expect(find.text('Required'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Draft');
      // Render the dirty state before the next user gesture; enterText does
      // not pump a frame, so the old footer/PopScope would still be clean.
      await tester.pumpAndSettle();
      if (presentation == EntityEditorPresentation.dialog) {
        expect(
          tester.widget<AppFormDialog>(find.byType(AppFormDialog)).dirty,
          isTrue,
        );
      } else {
        expect(
          tester.widget<FormPageTemplate>(find.byType(FormPageTemplate)).dirty,
          isTrue,
        );
      }
      await tester.tap(_cancel);
      await tester.pumpAndSettle();
      expect(find.text(TemplateKeys.unsavedChanges.en), findsOneWidget);
      // Dismiss the confirmation, not the editor.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(EntityEditor), findsOneWidget);
      await tester.tap(_save);
      await tester.pump();
      expect(saves, 1);
      expect(tester.widget<AppButton>(_save).onPressed, isNull);
      expect(tester.widget<AppButton>(_cancel).onPressed, isNull);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(EntityEditor), findsOneWidget);
      next.complete(
        const EntityEditorFailure(
          CommonKeys.unknownError,
          fieldErrors: {'name': CommonKeys.unknownError},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(CommonKeys.unknownError.en), findsWidgets);
      expect(find.byType(EntityEditor), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'Draft',
      );

      await tester.enterText(find.byType(TextFormField), 'Corrected');
      await tester.pumpAndSettle();
      next = Completer<EntityEditorOutcome>();
      await tester.tap(_save);
      await tester.pump();
      next.complete(const EntityEditorSuccess(42));
      await tester.pumpAndSettle();
      expect(result, 42);
      expect(saves, 2);
    });
  }
}
