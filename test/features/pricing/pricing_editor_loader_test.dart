import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_editor_loader.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_editor_loader.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import '../../helpers/localized_app.dart';

class _LoaderRepository implements PricingRepository {
  final List<Future<Either<Failure, List<PricingLookupOption>>>>
  currencyResponses = [];
  final List<Future<Either<Failure, List<PricingRulePriceList>>>>
  ruleListResponses = [];
  int currencyRequests = 0;
  int ruleListRequests = 0;

  @override
  Future<Either<Failure, List<PricingLookupOption>>> getLookup(
    String table, {
    String search = '',
  }) {
    if (table == 'currencies') currencyRequests++;
    if (currencyResponses.isNotEmpty) return currencyResponses.removeAt(0);
    return Future.value(const Right(<PricingLookupOption>[]));
  }

  @override
  Future<Either<Failure, List<PricingRulePriceList>>>
  getActivePricingRuleLists() {
    ruleListRequests++;
    if (ruleListResponses.isNotEmpty) return ruleListResponses.removeAt(0);
    return Future.value(const Right(<PricingRulePriceList>[]));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('price-list loader retries a failed currency lookup', (
    tester,
  ) async {
    final repository = _LoaderRepository()
      ..currencyResponses.add(Future.value(Left(NetworkFailure())))
      ..currencyResponses.add(Future.value(Left(NetworkFailure())));

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(body: PriceListEditorLoader(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppFormDialog), findsOneWidget);
    expect(repository.currencyRequests, 1);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(repository.currencyRequests, 2);
    expect(find.byType(AppFormDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('price-list loader ignores a lookup result after close', (
    tester,
  ) async {
    final repository = _LoaderRepository();
    final pending = Completer<Either<Failure, List<PricingLookupOption>>>();
    repository.currencyResponses.add(pending.future);

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(body: PriceListEditorLoader(repository: repository)),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(buildTestApp(home: const SizedBox.shrink()));

    pending.complete(const Right(<PricingLookupOption>[]));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('pricing-rule loader retries and opens the editor on success', (
    tester,
  ) async {
    final repository = _LoaderRepository()
      ..ruleListResponses.add(Future.value(Left(NetworkFailure())))
      ..ruleListResponses.add(
        Future.value(
          const Right([
            PricingRulePriceList(id: 3, name: 'Retail', code: 'RTL'),
          ]),
        ),
      );

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(body: PricingRuleEditorLoader(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppFormDialog), findsOneWidget);
    expect(repository.ruleListRequests, 1);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(repository.ruleListRequests, 2);
    expect(find.byType(PricingRuleV2EditorDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pricing-rule loader ignores lookup results after close', (
    tester,
  ) async {
    final repository = _LoaderRepository();
    final pending = Completer<Either<Failure, List<PricingRulePriceList>>>();
    repository.ruleListResponses.add(pending.future);

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(body: PricingRuleEditorLoader(repository: repository)),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(buildTestApp(home: const SizedBox.shrink()));

    pending.complete(const Right(<PricingRulePriceList>[]));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the direct pricing editor picks up read-only access after loading', (
    tester,
  ) async {
    final repository = _LoaderRepository();
    var readOnly = false;
    late StateSetter update;
    await tester.pumpWidget(buildTestApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (_, setState) {
            update = setState;
            return PricingRuleEditorLoader(
              repository: repository,
              embedded: true,
              readOnly: readOnly,
            );
          },
        ),
      ),
    ));
    await tester.pumpAndSettle();
    EntityEditorConfig config() => tester.widget<EntityEditor>(
      find.byType(EntityEditor),
    ).config;
    expect(config().presentation, EntityEditorPresentation.page);
    expect(config().canSave, isTrue);
    await tester.enterText(find.byType(TextFormField).first, 'Retained draft');
    await tester.pump();
    expect(config().isDirty(), isTrue);

    update(() => readOnly = true);
    await tester.pumpAndSettle();
    expect(config().canSave, isFalse);
    expect(find.text('Retained draft'), findsOneWidget);
    expect(repository.ruleListRequests, 1);
  });

  testWidgets('new pricing rule clear-all can be undone', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: PricingRuleV2EditorDialog(
            repository: _LoaderRepository(),
            priceLists: const [],
            lookups: const {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Temporary rule');
    await tester.enterText(find.byType(TextFormField).last, 'Temporary note');
    await tester.pump();

    final context = tester.element(find.byType(AppFormDialog));
    await tester.tap(
      find.byTooltip(TemplateKeys.clearAllFields.tr(context: context)),
    );
    await tester.pumpAndSettle();

    var fields = tester.widgetList<AppTextField>(find.byType(AppTextField));
    expect(fields.first.controller.text, isEmpty);
    expect(fields.last.controller.text, isEmpty);

    await tester.tap(find.text(CommonKeys.undo.tr(context: context)));
    await tester.pumpAndSettle();
    fields = tester.widgetList<AppTextField>(find.byType(AppTextField));
    expect(fields.first.controller.text, 'Temporary rule');
    expect(fields.last.controller.text, 'Temporary note');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'editing a pricing rule restores original values and supports undo',
    (tester) async {
      final original = PricingRule(
        id: 12,
        name: 'Original rule',
        notes: 'Original note',
        priority: 4,
      );
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: PricingRuleV2EditorDialog(
              repository: _LoaderRepository(),
              priceLists: const [],
              lookups: const {},
              rule: original,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Changed rule');
      await tester.enterText(find.byType(TextFormField).last, 'Changed note');
      await tester.pump();

      final context = tester.element(find.byType(AppFormDialog));
      await tester.tap(
        find.byTooltip(TemplateKeys.restoreOriginalValues.tr(context: context)),
      );
      await tester.pumpAndSettle();

      var fields = tester.widgetList<AppTextField>(find.byType(AppTextField));
      expect(fields.first.controller.text, 'Original rule');
      expect(fields.last.controller.text, 'Original note');

      await tester.tap(find.text(CommonKeys.undo.tr(context: context)));
      await tester.pumpAndSettle();
      fields = tester.widgetList<AppTextField>(find.byType(AppTextField));
      expect(fields.first.controller.text, 'Changed rule');
      expect(fields.last.controller.text, 'Changed note');
      expect(tester.takeException(), isNull);
    },
  );
}
