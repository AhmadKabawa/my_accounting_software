import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_targets_section.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

import '../../helpers/localized_app.dart';

typedef _LookupResult = Either<Failure, List<PricingLookupOption>>;

class _Repository implements PricingRepository {
  final requests = <(String, String, Completer<_LookupResult>)>[];

  @override
  Future<_LookupResult> getLookup(String table, {String search = ''}) {
    final result = Completer<_LookupResult>();
    requests.add((table, search, result));
    return result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('target types keep selections and use the latest lookup', (
    tester,
  ) async {
    final repository = _Repository();
    final selected = <String, Set<int>>{};
    final typesFinder = find.byType(AppChipSelect<String>);
    final pickerFinder = find.byType(CoreEntityPickerField<int>);
    CoreEntityPickerField<int> picker() => tester.widget(pickerFinder);

    await tester.pumpWidget(buildTestApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, update) => SingleChildScrollView(
            child: PricingRuleV2TargetsSection(
              repository: repository,
              rule: null,
              lookups: const {
                'categories': [PricingLookupOption(id: 1, label: 'Initial')],
              },
              selected: selected,
              readOnly: false,
              onChanged: (type, ids) => update(() => selected[type] = ids),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(pickerFinder, findsNothing);

    tester.widget<AppChipSelect<String>>(typesFinder).onChanged({'category'});
    await tester.pumpAndSettle();
    expect(picker().options.single.label, 'Initial');
    picker().onChanged([1]);
    await tester.pumpAndSettle();

    void search(String query) => picker().onQueryChanged!(
      query, const {}, null, AppEntitySortDirection.ascending,
    );

    search('old');
    search('current');
    expect(repository.requests.map((request) => (request.$1, request.$2)), [
      ('categories', 'old'),
      ('categories', 'current'),
    ]);
    repository.requests[1].$3.complete(const Right([
      PricingLookupOption(id: 2, label: 'Current'),
    ]));
    await tester.pumpAndSettle();
    repository.requests[0].$3.complete(const Left(NetworkFailure()));
    await tester.pumpAndSettle();
    expect(picker().options.single.label, 'Current');
    expect(picker().loadError, isNull);
    expect(find.text('Initial'), findsOneWidget);

    tester.widget<AppChipSelect<String>>(typesFinder).onChanged({});
    await tester.pumpAndSettle();
    expect(pickerFinder, findsNothing);
    expect(selected['category'], {1});
    expect(find.text('Initial'), findsOneWidget);

    tester.widget<AppChipSelect<String>>(typesFinder).onChanged({'category'});
    await tester.pumpAndSettle();
    search('retry me');
    repository.requests.last.$3.complete(const Left(NetworkFailure()));
    await tester.pumpAndSettle();
    expect(picker().loadError, isNotNull);
    picker().onRetry!();
    expect(repository.requests.last.$2, 'retry me');
    repository.requests.last.$3.complete(const Right([]));
    await tester.pumpAndSettle();
    expect(picker().loadError, isNull);
    expect(picker().options, isEmpty);
    expect(selected['category'], {1});
  });
}
