import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/quick_create_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_quick_create_dialog/app_quick_create_dialog.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  Future<void> openDialog(
    WidgetTester tester, {
    required QuickCreateSave onSave,
    String initialName = 'Acme',
  }) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => AppQuickCreateDialog.show(
                context,
                initialName: initialName,
                titleKey: QuickCreateDialogKeys.title,
                nameLabelKey: QuickCreateDialogKeys.name,
                codeLabelKey: QuickCreateDialogKeys.codeOptional,
                onSave: onSave,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('validates a required name', (tester) async {
    var saves = 0;
    await openDialog(
      tester,
      initialName: '',
      onSave: (_) async {
        saves++;
        return const Right(QuickCreateResult(id: 1, name: 'Acme'));
      },
    );

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a name'), findsOneWidget);
    expect(saves, 0);
  });

  testWidgets('limits the name to 150 characters', (tester) async {
    await openDialog(
      tester,
      initialName: '',
      onSave: (_) async =>
          const Right(QuickCreateResult(id: 1, name: 'Acme')),
    );

    final nameField = find.byType(TextFormField).first;
    await tester.enterText(nameField, List.filled(151, 'x').join());
    await tester.pump();

    expect(
      tester.widget<TextFormField>(nameField).controller!.text.length,
      QuickCreateDialogLimits.nameLength,
    );
  });

  testWidgets('returns the created result after successful save', (
    tester,
  ) async {
    QuickCreateResult? result;
    await tester.pumpWidget(
      buildTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await AppQuickCreateDialog.show(
                  context,
                  initialName: 'Acme',
                  titleKey: QuickCreateDialogKeys.title,
                  nameLabelKey: QuickCreateDialogKeys.name,
                  codeLabelKey: QuickCreateDialogKeys.codeOptional,
                  onSave: (_) async =>
                      const Right(QuickCreateResult(id: 9, name: 'Acme')),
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
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(result, const QuickCreateResult(id: 9, name: 'Acme'));
  });

  testWidgets('returns null when cancelled', (tester) async {
    QuickCreateResult? result;
    await tester.pumpWidget(
      buildTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await AppQuickCreateDialog.show(
                  context,
                  initialName: 'Acme',
                  titleKey: QuickCreateDialogKeys.title,
                  nameLabelKey: QuickCreateDialogKeys.name,
                  codeLabelKey: QuickCreateDialogKeys.codeOptional,
                  onSave: (_) async =>
                      const Right(QuickCreateResult(id: 9, name: 'Acme')),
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
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(result, isNull);
  });

  testWidgets('cannot dismiss the dialog while saving', (tester) async {
    final pending = Completer<Either<Failure, QuickCreateResult>>();
    await openDialog(tester, onSave: (_) => pending.future);

    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.tapAt(const Offset(2, 2));
    await tester.pump();
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(find.byType(AlertDialog), findsOneWidget);

    pending.complete(const Right(QuickCreateResult(id: 9, name: 'Acme')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('shows a returned save failure', (tester) async {
    await openDialog(
      tester,
      onSave: (_) async => Left(ValidationFailure(
        messageKey: QuickCreateDialogKeys.nameRequired,
      )),
    );

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a name'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('fits a 360 pixel viewport without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await openDialog(
      tester,
      onSave: (_) async =>
          const Right(QuickCreateResult(id: 1, name: 'Acme')),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}
