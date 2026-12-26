import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';

import '../../../helpers/localized_app.dart';

void main() {
  testWidgets('counts distinguish zero and an unavailable response', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final counts = Completer<List<int?>>();
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: ListQueryStats<bool>(
            requestKey: 1,
            items: const [
              StatItem(
                labelKey: CommonKeys.save,
                icon: AppIcons.check,
                filter: true,
                value: null,
                tone: AppBadgeTone.success,
              ),
              StatItem(
                labelKey: CommonKeys.cancel,
                icon: AppIcons.close,
                filter: false,
                value: null,
                tone: AppBadgeTone.neutral,
              ),
            ],
            loadCounts: () => counts.future,
          ),
        ),
      ),
    );
    expect(find.text('0'), findsNothing);
    counts.complete([0, null]);
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);
    expect(find.text(CommonKeys.unavailable.en), findsOneWidget);
  });
}
