import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/test_key.dart';

const _label = TestKey('test.crudCard.sku');

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('applies an explicit subtitle direction in RTL layouts', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.rtl,
        home: Scaffold(
          body: CrudCard(
            title: 'EU',
            subtitle: 'EU-42',
            subtitleDirection: TextDirection.ltr,
          ),
        ),
      ),
    );

    final subtitle = find.text('EU-42');
    expect(subtitle, findsOneWidget);
    expect(
      tester
          .widget<Directionality>(
            find
                .ancestor(of: subtitle, matching: find.byType(Directionality))
                .first,
          )
          .textDirection,
      TextDirection.ltr,
    );
  });

  testWidgets('renders title, subtitle, image, status and metadata', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: CrudCard(
            title: 'Nike',
            subtitle: 'Sportswear',
            image: const Icon(Icons.image),
            status: const Text('Active'),
            info: const [CrudCardInfo(label: _label, value: 'NK-01')],
          ),
        ),
      ),
    );

    expect(find.text('Nike'), findsOneWidget);
    expect(find.text('Sportswear'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('test.crudCard.sku: NK-01'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
