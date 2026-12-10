import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import '../../helpers/screen_matrix.dart';

void main() {
  testWidgets('starts collapsed and expands when its header is activated', (
    tester,
  ) async {
    await pumpScreenMatrix(
      tester,
      width: 390,
      direction: TextDirection.ltr,
      dark: false,
      home: const Scaffold(
        body: AppCollapsible(
          header: Text('Advanced settings'),
          child: Text('Advanced content'),
        ),
      ),
    );

    expect(find.text('Advanced content'), findsNothing);
    await tester.tap(find.text('Advanced settings'));
    await tester.pumpAndSettle();
    expect(find.text('Advanced content'), findsOneWidget);
    expect(find.bySemanticsLabel('Advanced settings'), findsNothing);
  });
}
