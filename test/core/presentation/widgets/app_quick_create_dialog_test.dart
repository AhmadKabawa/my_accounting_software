import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_quick_create_dialog/app_quick_create_dialog.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('validates a required name', (tester) async {
    var saves = 0;
    await tester.pumpWidget(
      buildTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => AppQuickCreateDialog.show(
                context,
                initialName: '',
                onSave: (_) async {
                  saves++;
                  return null;
                },
              ),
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

    expect(find.text('Enter a name'), findsOneWidget);
    expect(saves, 0);
  });

  testWidgets('limits the name to 150 characters', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => AppQuickCreateDialog.show(
                context,
                initialName: '',
                onSave: (_) async => null,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final nameField = find.byType(TextFormField).first;
    await tester.enterText(nameField, List.filled(151, 'x').join());
    await tester.pump();

    expect(
      tester.widget<TextFormField>(nameField).controller!.text.length,
      150,
    );
  });

  testWidgets('returns the submitted draft after successful save', (
    tester,
  ) async {
    QuickCreateDraft? result;
    await tester.pumpWidget(
      buildTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await AppQuickCreateDialog.show(
                  context,
                  initialName: 'Acme',
                  onSave: (_) async => null,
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

    expect(result, const QuickCreateDraft(name: 'Acme'));
  });

  testWidgets('returns null when cancelled', (tester) async {
    QuickCreateDraft? result;
    await tester.pumpWidget(
      buildTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await AppQuickCreateDialog.show(
                  context,
                  initialName: 'Acme',
                  onSave: (_) async => null,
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
}
