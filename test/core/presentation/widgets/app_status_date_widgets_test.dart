import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/status_filter_dropdown.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/test_key.dart';

const _active = TestKey('Active');
const _inactive = TestKey('Inactive');
const _allStatuses = TestKey('All statuses');
const _statusLabel = TestKey('Status');

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('AppStatusBadge maps active and inactive to semantic tones', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: const Scaffold(
          body: Wrap(
            children: [
              AppStatusBadge(
                isActive: true,
                activeLabel: _active,
                inactiveLabel: _inactive,
              ),
              AppStatusBadge(
                isActive: false,
                activeLabel: _active,
                inactiveLabel: _inactive,
              ),
            ],
          ),
        ),
      ),
    );

    final badges = tester.widgetList<AppBadge>(find.byType(AppBadge)).toList();
    expect(badges, hasLength(2));
    expect(badges[0].tone, AppBadgeTone.success);
    expect(badges[1].tone, AppBadgeTone.neutral);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Inactive'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'StatusFilterDropdown selects a state without nullable clearing',
    (tester) async {
      var selected = StatusFilterValue.all;
      await tester.pumpWidget(
        buildTestApp(
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: StatusFilterDropdown(
                value: selected,
                onChanged: (value) => setState(() => selected = value),
                labelKey: _statusLabel,
                allStatusesKey: _allStatuses,
                activeKey: _active,
                inactiveKey: _inactive,
              ),
            ),
          ),
        ),
      );

      final dropdown = tester.widget<SearchableDropdown<StatusFilterValue>>(
        find.byType(SearchableDropdown<StatusFilterValue>),
      );
      expect(dropdown.clearable, isFalse);
      expect(dropdown.mode, SearchableDropdownMode.panel);

      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Active'));
      await tester.pumpAndSettle();

      expect(selected, StatusFilterValue.active);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('AppDateText renders Syria UTC+3 date and time', (tester) async {
    final value = DateTime.utc(2026, 1, 1, 0, 30);
    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en', 'US'),
        home: Scaffold(body: AppDateText(value: value)),
      ),
    );

    final context = tester.element(find.byType(AppDateText));
    final localizations = MaterialLocalizations.of(context);
    final syriaDate = AppDateFormatter.toSyria(value);
    final expected =
        '${localizations.formatMediumDate(syriaDate)} '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(syriaDate))}';
    expect(find.text(expected), findsOneWidget);
  });

  testWidgets('AppDateText supports date-only and null values', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en', 'US'),
        home: Scaffold(
          body: Column(
            children: [
              AppDateText(value: DateTime.utc(2026, 1, 1), dateOnly: true),
              const AppDateText(value: null),
            ],
          ),
        ),
      ),
    );

    final context = tester.element(find.byType(AppDateText).first);
    final localizations = MaterialLocalizations.of(context);
    expect(
      find.text(localizations.formatMediumDate(DateTime.utc(2026, 1, 1, 3))),
      findsOneWidget,
    );
    expect(find.text(CommonKeys.noValue.en), findsOneWidget);
  });

  testWidgets('ValueOrDash trims values and renders the shared empty label', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: const Scaffold(
          body: Column(
            children: [
              ValueOrDash(value: '  SKU-01  '),
              ValueOrDash(value: '  '),
              ValueOrDash(value: null),
            ],
          ),
        ),
      ),
    );

    expect(find.text('SKU-01'), findsOneWidget);
    expect(find.text(CommonKeys.noValue.en), findsNWidgets(2));
  });
}
