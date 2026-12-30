import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/localized_app.dart';

void main() {
  testWidgets('grid passes pane width and uses the requested columns', (tester) async {
    await tester.pumpWidget(buildTestApp(
      home: Scaffold(
        body: SizedBox(
          width: 360,
          child: AppDataGrid<int>(
            rows: const [1, 2, 3],
            rowId: (n) => n,
            gridColumns: (_, width) {
              expect(width, 360);
              return 2;
            },
            gridItemBuilder: (_, n) => Text('$n'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    double y(int n) => tester.getTopLeft(find.text('$n')).dy;
    expect(y(1), y(2));
    expect(y(3), greaterThan(y(1)));
  });
}
