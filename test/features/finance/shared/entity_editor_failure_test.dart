import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import '../../../helpers/localized_app.dart';

void main() {
  testWidgets("save failure keeps the user's unsaved field values",
      (tester) async {
    useTranslations(const Locale('en'));
    final name = TextEditingController(text: 'Original');
    var attempts = 0;
    addTearDown(name.dispose);

    await tester.pumpWidget(buildTestApp(
      home: Scaffold(
        body: EntityEditor(
          config: EntityEditorConfig(
            titleKey: CommonKeys.appName,
            presentation: EntityEditorPresentation.page,
            changes: name,
            isDirty: () => name.text != 'Original',
            builder: (_, scope) => TextField(
              controller: name,
              enabled: !scope.busy,
            ),
            onSave: () async {
              attempts++;
              return const EntityEditorFailure(CommonKeys.unknownError);
            },
          ),
        ),
      ),
      locale: const Locale('en'),
      direction: TextDirection.ltr,
    ));

    await tester.enterText(find.byType(TextField), 'Keep this draft');
    await tester.pump();
    await tester.tap(find.text(CommonKeys.save.en));
    await tester.pumpAndSettle();

    expect(attempts, 1);
    expect(name.text, 'Keep this draft');
    expect(find.text(CommonKeys.unknownError.en), findsOneWidget);
  });
}
