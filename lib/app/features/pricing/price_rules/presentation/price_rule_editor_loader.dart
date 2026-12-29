import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

/// Shows the dialog shell immediately and loads the editor data inside it.
class PricingRuleEditorLoader extends StatefulWidget {
  const PricingRuleEditorLoader({
    super.key,
    required this.repository,
    this.item,
    this.ruleId,
    this.embedded = false,
    this.duplicate = false,
    this.readOnly = false,
    this.productId,
    this.priceListId,
    this.suggestedPriority,
  });

  final PricingRepository repository;
  final PriceRule? item;
  final int? ruleId;
  final bool embedded;
  final bool duplicate;
  final bool readOnly;
  final int? productId;
  final int? priceListId;
  final int? suggestedPriority;

  @override
  State<PricingRuleEditorLoader> createState() =>
      _PricingRuleEditorLoaderState();
}

class _PricingRuleEditorLoaderState extends State<PricingRuleEditorLoader> {
  static const _lookupNames = [
    'products',
    'categories',
    'tags',
    'brands',
    'product_types',
  ];

  ({
    PricingRule? rule,
    List<PricingRulePriceList> lists,
    Map<String, List<PricingLookupOption>> lookups,
  })? _data;
  AppKey? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repository = widget.repository;
    final ruleId = widget.ruleId ?? widget.item?.id;
    // Every request starts now; none waits for another.
    final ruleRequest = ruleId == null
        ? null
        : repository.getPricingRule(ruleId);
    final listsRequest = repository.getActivePricingRuleLists();
    final lookupRequests = Future.wait([
      if (widget.productId == null)
        for (final name in _lookupNames) repository.getLookup(name),
    ]);

    AppKey? error;
    PricingRule? rule;
    if (ruleRequest != null) {
      (await ruleRequest).fold(
        (failure) => error = failure.messageKey,
        (value) => rule = value,
      );
    }
    var lists = <PricingRulePriceList>[];
    (await listsRequest).fold(
      (failure) => error ??= failure.messageKey,
      (rows) => lists = rows,
    );
    final results = await lookupRequests;
    if (!mounted) return;

    final lookups = <String, List<PricingLookupOption>>{};
    for (var index = 0; index < results.length; index++) {
      lookups[_lookupNames[index]] = results[index].fold((failure) {
        MessageViewWidgets.showMessage(
          context,
          messageKey: failure.messageKey,
          type: MessageType.error,
        );
        return <PricingLookupOption>[];
      }, (rows) => rows.toList());
    }
    if (widget.productId != null &&
        widget.priceListId != null &&
        !lists.any((list) => list.id == widget.priceListId)) {
      error ??= PricingKeys.ruleProductListUnavailable;
    }
    final source = rule;
    if (widget.duplicate && source != null) {
      rule = PricingRule(
        name: source.name,
        notes: source.notes,
        priority: source.priority,
        lines: source.lines,
        targets: source.targets,
      );
    }
    setState(() {
      _error = error;
      if (error != null) return;
      _data = (rule: rule, lists: lists, lookups: lookups);
    });
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_data case final data?) {
      return PricingRuleV2EditorDialog(
        repository: widget.repository,
        embedded: widget.embedded,
        rule: data.rule,
        priceLists: data.lists,
        lookups: data.lookups,
        readOnly: widget.readOnly,
        lockedProductId: widget.productId,
        initialPriceListId: widget.priceListId,
        initialPriority: widget.suggestedPriority,
      );
    }
    final isNew =
        (widget.item == null && widget.ruleId == null) || widget.duplicate;
    return EntityEditor(
      config: EntityEditorConfig(
        presentation: widget.embedded
            ? EntityEditorPresentation.page
            : EntityEditorPresentation.dialog,
        titleKey: isNew ? PricingKeys.addRule : PricingKeys.editRule,
        subtitleKey: PricingKeys.subtitle,
        isEditing: !isNew,
        isDirty: () => false,
        state: _error == null ? AppPageState.loading : AppPageState.error,
        loadError: _error,
        canSave: false,
        onRetry: _retry,
        onSave: () async => null,
        builder: (_, _) => const SizedBox.shrink(),
      ),
    );
  }
}
