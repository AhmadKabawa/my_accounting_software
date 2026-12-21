import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_constraint.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  const first = ValueKey('first');
  const second = ValueKey('second');
  const third = ValueKey('third');
  const full = ValueKey('full');
  const section = ValueKey('section');

  Widget control(Key key, AppFieldWidth width) => FormFieldConstraint(
    fieldWidth: width,
    child: SizedBox(
      key: key,
      width: double.infinity,
      height: AppComponentSize.medium.mobile,
    ),
  );

  for (final size in const [Size(360, 800), Size(800, 900), Size(1200, 900)]) {
    for (final direction in TextDirection.values) {
      testWidgets('form rows and sections at ${size.width} ${direction.name}', (
        tester,
      ) async {
        setScreenSize(tester, size);
        await tester.pumpWidget(
          buildTestApp(
            direction: direction,
            home: Scaffold(
              body: SingleChildScrollView(
                child: FormSection(
                  key: section,
                  title: CommonKeys.save,
                  description: CommonKeys.cancel,
                  children: [
                    FormFieldRow(
                      children: [
                        control(first, AppFieldWidth.extraSmall),
                        control(second, AppFieldWidth.small),
                        control(third, AppFieldWidth.medium),
                      ],
                    ),
                    FormFieldRow(
                      children: [
                        SizedBox(
                          key: full,
                          height: AppComponentSize.medium.mobile,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text(CommonKeys.save.en), findsOneWidget);
        expect(find.text(CommonKeys.cancel.en), findsOneWidget);
        final context = tester.element(find.byKey(section));
        final gap = context.ui.spacing.smMd;
        final a = tester.getRect(find.byKey(first));
        final b = tester.getRect(find.byKey(second));
        final c = tester.getRect(find.byKey(third));
        final f = tester.getRect(find.byKey(full));
        expect(a.width, AppFieldWidth.extraSmall.of(context));
        expect(b.width, AppFieldWidth.small.of(context));
        expect(c.width, AppFieldWidth.medium.of(context));
        expect(f.width, size.width);
        if (size.width == 360) {
          expect(b.top - a.bottom, closeTo(gap, 0.01));
          expect(c.top - b.bottom, closeTo(gap, 0.01));
          if (direction == TextDirection.ltr) {
            expect(a.left, b.left);
          } else {
            expect(a.right, b.right);
          }
        } else {
          expect(a.top, b.top);
          expect(b.top, c.top);
          final horizontal = direction == TextDirection.ltr
              ? b.left - a.right
              : a.left - b.right;
          expect(horizontal, closeTo(gap, 0.01));
        }
        expect(f.top - c.bottom, closeTo(gap, 0.01));
      });

      testWidgets('explicit input widths at ${size.width} ${direction.name}', (
        tester,
      ) async {
        setScreenSize(tester, size);
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        const textKey = ValueKey('text-field');
        const dateKey = ValueKey('date-field');
        const pickerKey = ValueKey('picker-field');
        await tester.pumpWidget(
          buildTestApp(
            direction: direction,
            home: Scaffold(
              body: FormSection(
                children: [
                  AppTextField(
                    key: textKey,
                    controller: controller,
                    labelKey: CommonKeys.save,
                    fieldWidth: AppFieldWidth.small,
                  ),
                  AppDatePickerField(
                    key: dateKey,
                    label: CommonKeys.updatedAt,
                    value: DateTime(2026, 12, 19),
                    onChanged: (_) {},
                    fieldWidth: AppFieldWidth.small,
                  ),
                  CoreEntityPickerField<int>(
                    key: pickerKey,
                    options: const [],
                    onChanged: (_) {},
                    fieldWidth: AppFieldWidth.medium,
                  ),
                ],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        final context = tester.element(find.byKey(textKey));
        final textInput = find.descendant(
          of: find.byKey(textKey),
          matching: find.byType(TextField),
        );
        final dateInput = find.descendant(
          of: find.byKey(dateKey),
          matching: find.byType(TextField),
        );
        final picker = find.descendant(
          of: find.byKey(pickerKey),
          matching: find.byType(AppEntityPicker<int>),
        );
        expect(tester.getSize(textInput).width, AppFieldWidth.small.of(context));
        expect(tester.getSize(dateInput).width, AppFieldWidth.small.of(context));
        expect(tester.getSize(picker).width, AppFieldWidth.medium.of(context));
      });
    }
  }

  testWidgets('a narrow pane on desktop stacks and clamps fields', (
    tester,
  ) async {
    setScreenSize(tester, const Size(1200, 900));
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Align(
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(
              width: 240,
              child: FormFieldRow(
                children: [
                  control(first, AppFieldWidth.medium),
                  control(second, AppFieldWidth.small),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byKey(first)).width, 240);
    final a = tester.getRect(find.byKey(first));
    final b = tester.getRect(find.byKey(second));
    expect(b.top, greaterThan(a.bottom));
  });

  testWidgets('four fields wrap rather than squeezing at tablet width', (
    tester,
  ) async {
    setScreenSize(tester, const Size(800, 900));
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: FormFieldRow(
            children: [
              control(first, AppFieldWidth.medium),
              control(second, AppFieldWidth.medium),
              control(third, AppFieldWidth.medium),
              control(full, AppFieldWidth.medium),
            ],
          ),
        ),
      ),
    );
    final a = tester.getRect(find.byKey(first));
    final b = tester.getRect(find.byKey(second));
    final c = tester.getRect(find.byKey(third));
    final d = tester.getRect(find.byKey(full));
    final context = tester.element(find.byKey(first));
    expect(a.top, b.top);
    expect(c.top, d.top);
    expect(c.top - a.bottom, closeTo(context.ui.spacing.smMd, 0.01));
    expect(a.width, AppFieldWidth.medium.of(context));
    expect(d.width, a.width);
    expect(tester.takeException(), isNull);
  });

  testWidgets('validation stays visible and does not remove sibling fields', (
    tester,
  ) async {
    setScreenSize(tester, const Size(360, 800));
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: FormSection(
              children: [
                FormFieldRow(
                  children: [
                    AppTextField(
                      controller: controller,
                      labelKey: CommonKeys.save,
                      fieldWidth: AppFieldWidth.medium,
                      validator: (_) => 'Required value',
                    ),
                    control(second, AppFieldWidth.small),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Required value'), findsOneWidget);
    expect(find.byKey(second), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty sections and rows do not reserve space', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: const Scaffold(
          body: Column(
            children: [
              FormSection(key: section, children: []),
              FormFieldRow(key: first, children: []),
            ],
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(section)).height, 0);
    expect(tester.getSize(find.byKey(first)).height, 0);
    expect(tester.takeException(), isNull);
  });
}
