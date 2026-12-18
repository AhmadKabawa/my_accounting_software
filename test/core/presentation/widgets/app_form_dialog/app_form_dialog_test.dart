import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../../../helpers/localized_app.dart';
import '../../../../helpers/test_key.dart';

const _title = TestKey('test.formDialog.title');
const _longTitle = TestKey(
  'This is a very long form dialog title used to verify title ellipsis',
);
const _subtitle = TestKey('test.formDialog.subtitle');
const _error = TestKey('test.formDialog.error');
const _desktop = Size(1280, 800);
const _mobile = Size(360, 800);

bool? _result;

Finder _button(Object key) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == key,
);

AppButton _appButton(WidgetTester tester, Object key) =>
    tester.widget<AppButton>(_button(key));

Future<void> _open(
  WidgetTester tester, {
  Size size = _desktop,
  bool busy = false,
  bool dirty = false,
  bool sheetOnTablet = false,
  AppKey? errorKey,
  bool isEditing = false,
  VoidCallback? Function()? onClearAll,
  VoidCallback? Function()? onRestoreOriginal,
  Widget child = const SizedBox(height: 160),
  AppKey titleKey = _title,
}) async {
  _result = null;
  setScreenSize(tester, size);
  await tester.pumpWidget(
    buildTestApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              _result = await showAppFormDialog<bool>(
                context,
                sheetOnTablet: sheetOnTablet,
                (_) => AppFormDialog(
                  titleKey: titleKey,
                  subtitleKey: _subtitle,
                  errorKey: errorKey,
                  dirty: dirty,
                  busy: busy,
                  isEditing: isEditing,
                  onClearAll: onClearAll,
                  onRestoreOriginal: onRestoreOriginal,
                  onSave: () async {},
                  child: child,
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('busy blocks Escape, system back and cancel', (tester) async {
    await _open(tester, busy: true);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));

    expect(_appButton(tester, CommonKeys.cancel).onPressed, isNull);
    expect(_appButton(tester, CommonKeys.save).isLoading, isTrue);
    expect(find.byType(Dialog), findsOneWidget);
    expect(_result, isNull);
  });

  testWidgets('dirty close asks for confirmation', (tester) async {
    await _open(tester, dirty: true);

    await tester.tap(_button(CommonKeys.cancel));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNWidgets(2));
    await tester.tap(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppButton &&
            widget.labelKey == TemplateKeys.discardChanges,
      ),
    );
    await tester.pumpAndSettle();

    expect(_result, isFalse);
  });

  testWidgets('clean close closes without confirmation', (tester) async {
    await _open(tester);

    await tester.tap(_button(CommonKeys.cancel));
    await tester.pumpAndSettle();

    expect(_result, isFalse);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('barrier tap closes a clean form without saving', (tester) async {
    await _open(tester);

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(_result, isNull);
  });

  testWidgets('barrier tap asks before closing a dirty form', (tester) async {
    await _open(tester, dirty: true);

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNWidgets(2));
    expect(find.text(TemplateKeys.unsavedChanges.en), findsOneWidget);
    await tester.tap(_button(TemplateKeys.continueEditing));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(_result, isNull);
  });

  testWidgets('header close button is always available on desktop', (
    tester,
  ) async {
    await _open(tester);

    expect(find.byTooltip(TemplateKeys.closeForm.en), findsOneWidget);
    await tester.tap(find.byTooltip(TemplateKeys.closeForm.en));
    await tester.pumpAndSettle();

    expect(_result, isFalse);
  });

  testWidgets(
    'add form focuses its first field on desktop, not header actions',
    (tester) async {
      await _open(
        tester,
        size: _desktop,
        dirty: true,
        onClearAll: () => () {},
        onRestoreOriginal: () => () {},
        child: const TextField(),
      );

      final firstField = tester.widget<EditableText>(find.byType(EditableText));
      expect(firstField.focusNode.hasFocus, isTrue);
      expect(find.byTooltip(TemplateKeys.clearAllFields.en), findsOneWidget);
      expect(
        find.byTooltip(TemplateKeys.restoreOriginalValues.en),
        findsOneWidget,
      );
      expect(find.byTooltip(TemplateKeys.closeForm.en), findsOneWidget);
      expect(FocusManager.instance.primaryFocus, firstField.focusNode);
    },
  );

  testWidgets('add form focuses its first field on phone, not header actions', (
    tester,
  ) async {
    await _open(
      tester,
      size: _mobile,
      dirty: true,
      onClearAll: () => () {},
      onRestoreOriginal: () => () {},
      child: const TextField(),
    );

    final firstField = tester.widget<EditableText>(find.byType(EditableText));
    expect(firstField.focusNode.hasFocus, isTrue);
    expect(find.byTooltip(TemplateKeys.clearAllFields.en), findsOneWidget);
    expect(
      find.byTooltip(TemplateKeys.restoreOriginalValues.en),
      findsOneWidget,
    );
    expect(find.byTooltip(TemplateKeys.closeForm.en), findsOneWidget);
    expect(FocusManager.instance.primaryFocus, firstField.focusNode);
  });

  testWidgets('save is disabled for an unchanged edit form', (tester) async {
    await _open(tester, isEditing: true, dirty: false);

    expect(_appButton(tester, CommonKeys.save).onPressed, isNull);
  });

  testWidgets('clear-all runs immediately and exposes undo', (tester) async {
    var value = 'entered value';
    await _open(
      tester,
      dirty: true,
      onClearAll: () {
        final previous = value;
        value = '';
        return () => value = previous;
      },
    );

    await tester.tap(find.byTooltip(TemplateKeys.clearAllFields.en));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(value, isEmpty);
    await tester.tap(find.text(CommonKeys.undo.en));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(value, 'entered value');
  });

  testWidgets('restore-original runs immediately and exposes undo', (
    tester,
  ) async {
    var value = 'changed value';
    await _open(
      tester,
      dirty: true,
      isEditing: true,
      onRestoreOriginal: () {
        final previous = value;
        value = 'original value';
        return () => value = previous;
      },
    );

    await tester.tap(find.byTooltip(TemplateKeys.restoreOriginalValues.en));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(value, 'original value');
    await tester.tap(find.text(CommonKeys.undo.en));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(value, 'changed value');
  });

  testWidgets('mobile uses a full-height sheet without overflow', (
    tester,
  ) async {
    await _open(tester, size: _mobile, errorKey: _error);

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'mobile header puts actions beside an ellipsized title when it fits',
    (tester) async {
      await _open(
        tester,
        size: _mobile,
        titleKey: _longTitle,
        dirty: true,
        onClearAll: () => () {},
        onRestoreOriginal: () => () {},
      );

      final title = tester.widget<AppText>(
        find.byWidgetPredicate(
          (widget) => widget is AppText && widget.textKey == _longTitle,
        ),
      );
      expect(title.maxLines, 1);
      expect(title.useEllipsis, isTrue);
      final titleRect = tester.getRect(find.text(_longTitle.en));
      final closeRect = tester.getRect(
        find.byTooltip(TemplateKeys.closeForm.en),
      );
      expect(titleRect.center.dy, closeTo(closeRect.center.dy, 1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('mobile header keeps stacked actions when the title cannot fit', (
    tester,
  ) async {
    await _open(
      tester,
      size: const Size(200, 800),
      titleKey: _longTitle,
      dirty: true,
      onClearAll: () => () {},
      onRestoreOriginal: () => () {},
    );

    final titleRect = tester.getRect(find.text(_longTitle.en));
    final closeRect = tester.getRect(find.byTooltip(TemplateKeys.closeForm.en));
    expect(titleRect.bottom, lessThan(closeRect.top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('clean Escape closes the form', (tester) async {
    await _open(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(_result, isFalse);
  });

  testWidgets('dirty Escape uses the shared unsaved changes prompt', (
    tester,
  ) async {
    await _open(tester, dirty: true);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text(TemplateKeys.unsavedChanges.en), findsOneWidget);
  });

  group('mobile sheet dismissal', () {
    testWidgets('dragging a dirty sheet down does not close it', (
      tester,
    ) async {
      await _open(tester, size: _mobile, dirty: true);

      await tester.fling(
        find.byType(AppFormDialog),
        const Offset(0, 600),
        2000,
      );
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(_result, isNull);
    });

    testWidgets('dragging a clean sheet down does not close it either', (
      tester,
    ) async {
      await _open(tester, size: _mobile);

      await tester.fling(
        find.byType(AppFormDialog),
        const Offset(0, 600),
        2000,
      );
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('system back on a dirty sheet shows the unsaved prompt', (
      tester,
    ) async {
      await _open(tester, size: _mobile, dirty: true);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text(TemplateKeys.unsavedChanges.en), findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('cancel on a clean sheet closes it', (tester) async {
      await _open(tester, size: _mobile);

      await tester.tap(_button(CommonKeys.cancel));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(_result, isFalse);
    });

    testWidgets(
      'sheetOnTablet opens a bottom sheet on tablet while default stays dialog',
      (tester) async {
        const tablet = Size(900, 1000);
        await _open(tester, size: tablet, sheetOnTablet: false);
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);

        await tester.tap(_button(CommonKeys.cancel));
        await tester.pumpAndSettle();

        await _open(tester, size: tablet, sheetOnTablet: true);
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
