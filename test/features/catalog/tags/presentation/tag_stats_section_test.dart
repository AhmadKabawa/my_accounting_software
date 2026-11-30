import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/tags/domain/entity/tag_list_query.dart';
import 'package:accounting_software/app/features/catalog/tags/domain/entity/tag_stats.dart';
import 'package:accounting_software/app/features/catalog/tags/presentation/sections/tag_stats_section.dart';
import '../../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('renders loaded counts in the shared stats bar', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: const Scaffold(
          body: TagStatsSection(
            stats: TagStats(total: 5, active: 3, inactive: 2),
            selectedFilter: TagStatusFilter.all,
            onStatusSelected: _ignoreStatus,
          ),
        ),
      ),
    );

    expect(find.text('5'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });
}

void _ignoreStatus(TagStatusFilter _) {}
