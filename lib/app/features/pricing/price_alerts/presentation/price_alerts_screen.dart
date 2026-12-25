import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_rule_failures.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/price_alerts/domain/product_price_alerts.dart';

import 'widgets/price_alert_labels.dart';
import 'widgets/price_alerts_list.dart';

class PriceAlertsScreen extends StatelessWidget {
  const PriceAlertsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: sl<AccessCubit>(),
    builder: (context, state) {
      final access = sl<AccessCubit>();
      if (!state.isReady) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (!access.canAny([
        Permissions.pricing.manage,
        Permissions.costs.view,
      ])) {
        return const Scaffold(
          body: Center(child: AppText(PricingKeys.permissionRequired)),
        );
      }
      return const _PriceAlertsContent();
    },
  );
}

class _PriceAlertsContent extends StatefulWidget {
  const _PriceAlertsContent();
  @override
  State<_PriceAlertsContent> createState() => _PriceAlertsContentState();
}

class _PriceAlertsContentState extends State<_PriceAlertsContent> {
  static const _pageSize = 20;
  final IApiClient _api = sl<IApiClient>();
  final PricingRepository _pricing = sl<PricingRepository>();
  final _search = TextEditingController();
  List<PricingRulePriceList> _lists = const [];
  final List<ProductPriceAlerts> _products = [];
  PriceAlertsPage? _page;
  int? _listId;
  String? _type;
  String _query = '';
  bool _loading = true;
  Failure? _failure;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadLists());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadLists() async {
    setState(() {
      _loading = true;
      _failure = null;
    });
    final result = await _pricing.getActivePricingRuleLists();
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _failure = failure;
        _loading = false;
      }),
      (lists) {
        _lists = lists;
        _listId = lists.isEmpty ? null : lists.first.id;
        if (_listId == null) {
          setState(() => _loading = false);
        } else {
          unawaited(_load());
        }
      },
    );
  }

  /// Without [append] the results restart; late answers are ignored.
  Future<void> _load({bool append = false}) async {
    final listId = _listId;
    if (listId == null || (append && _loading)) return;
    final request = ++_request;
    setState(() {
      _loading = true;
      _failure = null;
      if (!append) {
        _products.clear();
        _page = null;
      }
    });
    final result = await _api.post<Map<String, dynamic>>(
      AppEndpoint('/rest/v1/rpc/get_price_alerts_by_product'),
      data: {
        'p_price_list_id': listId,
        'p_alert_type': _type,
        'p_search': _query,
        'p_offset': _products.length,
        'p_limit': _pageSize,
      },
      fromJson: (json) => json,
    );
    if (!mounted || request != _request) return;
    setState(() {
      _loading = false;
      switch (result) {
        case ApiSuccess(:final data):
          final page = PriceAlertsPage.fromJson(data);
          _page = page;
          final known = {for (final p in _products) p.productId};
          _products.addAll(
            page.items.where((p) => !known.contains(p.productId)),
          );
        case ApiFailure(:final exception):
          _failure = _mapFailure(exception);
      }
    });
  }

  Failure _mapFailure(AppException exception) {
    if (exception is ApiException && exception.errorCode == 'ERP16') {
      return const PermissionFailure(
        messageKey: PricingKeys.rulePermissionDenied,
      );
    }
    if (exception is ApiException && exception.errorCode == 'ERP22') {
      return PricingRuleServerFailure(exception.message);
    }
    return ExceptionMapper.map(exception);
  }

  Future<void> _fixPrice(ProductPriceAlerts product) async {
    await sl<ProductTaskLauncher>().open(
      context,
      moduleId: 'price',
      productId: product.productId,
      scope: product.variantIds,
    );
    if (mounted) await _load();
  }

  Widget _filter(String? type, AppKey label, int count) => ChoiceChip(
    label: AppText.raw(
      PricingKeys.alertTypeCount.tr(
        context: context,
        namedArgs: {
          'type': label.tr(context: context),
          'count': '$count',
        },
      ),
    ),
    selected: _type == type,
    onSelected: (_) {
      _type = type;
      unawaited(_load());
    },
  );

  @override
  Widget build(BuildContext context) {
    final gap = AppSpacing.sm.of(context);
    final page = _page;
    final canFix =
        sl.isRegistered<ProductTaskLauncher>() &&
        sl<ProductTaskLauncher>().canOpen('price');
    final hasMore = page != null && _products.length < page.totalCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.all(AppSpacing.md.of(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppText(
                PricingKeys.titleAlerts,
                type: AppTextType.titleMedium,
              ),
              SizedBox(height: gap),
              DropdownButtonFormField<int>(
                value: _listId,
                decoration: InputDecoration(
                  labelText: PricingKeys.priceList.tr(context: context),
                ),
                items: [
                  for (final list in _lists)
                    DropdownMenuItem(value: list.id, child: Text(list.name)),
                ],
                onChanged: (value) {
                  _listId = value;
                  unawaited(_load());
                },
              ),
              SizedBox(height: gap),
              AppTextField(
                controller: _search,
                labelKey: PricingKeys.alertSearch,
                prefixIcon: AppIcons.search,
                textInputAction: TextInputAction.search,
                onSubmitted: () {
                  _query = _search.text.trim();
                  unawaited(_load());
                },
              ),
              if (page != null) ...[
                SizedBox(height: gap),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: gap,
                    children: [
                      _filter(null, PricingKeys.alertFilterAll, page.allCount),
                      for (final type in priceAlertTypes)
                        if ((page.typeCounts[type] ?? 0) > 0 || type == _type)
                          _filter(
                            type,
                            priceAlertTypeKey(type),
                            page.typeCounts[type] ?? 0,
                          ),
                    ],
                  ),
                ),
              ],
              if (_loading) const LinearProgressIndicator(),
              if (_failure != null) ...[
                AppText(_failure!.messageKey),
                AppButton(
                  PricingKeys.retry,
                  variant: AppButtonVariant.secondary,
                  onPressed: _listId == null
                      ? _loadLists
                      : () => _load(append: _products.isNotEmpty),
                ),
              ],
            ],
          ),
        ),
        if (!_loading && _failure == null && _lists.isEmpty)
          const Expanded(child: Center(child: AppText(PricingKeys.listEmpty))),
        if (page != null)
          Expanded(
            child: PriceAlertsList(
              products: _products,
              baseCurrencyCode: page.baseCurrencyCode,
              onFixPrice: canFix ? _fixPrice : null,
              onLoadMore: hasMore && !_loading
                  ? () => _load(append: true)
                  : null,
            ),
          ),
      ],
    );
  }
}
