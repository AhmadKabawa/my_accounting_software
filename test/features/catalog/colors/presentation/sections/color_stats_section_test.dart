import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/entity/color_list_query.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/entity/color_stats.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/sections/color_stats_section.dart';
import '../../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('shows only verified lifecycle statistics', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ColorStatsSection(
            stats: const ColorStats(
              total: 12,
              active: 8,
              inactive: 4,
              used: 7,
              unused: 5,
            ),
            selectedFilter: ColorStatusFilter.all,
            onStatusSelected: (_) {},
          ),
        ),
      ),
    );

    expect(find.byType(AppCard), findsNWidgets(3));
    expect(find.textContaining('Coming soon'), findsNothing);
    expect(find.text('—'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
