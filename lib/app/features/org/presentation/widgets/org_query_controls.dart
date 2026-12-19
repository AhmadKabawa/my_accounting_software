import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_pagination_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/org_cubit.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';

class OrgQueryControls extends StatefulWidget {
  const OrgQueryControls({
    super.key,
    required this.query,
    required this.onSearch,
    required this.onQuery,
  });

  final OrgQuery query;
  final ValueChanged<String> onSearch;
  final ValueChanged<OrgQuery> onQuery;

  @override
  State<OrgQueryControls> createState() => _OrgQueryControlsState();
}

class _OrgQueryControlsState extends State<OrgQueryControls> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.query.search);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.query;
    final sort = query.sort.criteria.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _search,
          labelKey: OrgKeys.search,
          onChanged: widget.onSearch,
          suffix: AppIconButton(
            AppIcons.close,
            tooltipKey: OrgKeys.clearSearch,
            onPressed: () {
              _search.clear();
              widget.onSearch('');
            },
          ),
        ),
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          children: [
            for (final active in <bool?>[null, true, false])
              AppButton(
                active == null ? OrgKeys.all
                    : active ? OrgKeys.active : OrgKeys.inactive,
                variant: query.active == active
                    ? AppButtonVariant.primary : AppButtonVariant.outlined,
                onPressed: () => widget.onQuery(query.copyWith(
                  page: 1, active: active, clearActive: active == null,
                )),
              ),
            for (final field in OrgSortField.values)
              AppButton(
                field == OrgSortField.name ? OrgKeys.sortName : OrgKeys.sortCode,
                variant: sort.field == field
                    ? AppButtonVariant.primary : AppButtonVariant.outlined,
                onPressed: () => widget.onQuery(query.copyWith(
                  page: 1,
                  sort: SortCriteria.single(field, direction: sort.direction),
                )),
              ),
            AppButton(
              sort.ascending ? OrgKeys.ascending : OrgKeys.descending,
              variant: AppButtonVariant.outlined,
              onPressed: () => widget.onQuery(query.copyWith(
                page: 1,
                sort: SortCriteria.single(
                  sort.field,
                  direction: sort.ascending
                      ? SortDirection.descending : SortDirection.ascending,
                ),
              )),
            ),
          ],
        ),
      ],
    );
  }
}

class OrgResults<T> extends StatelessWidget {
  const OrgResults({
    super.key,
    required this.state,
    required this.empty,
    required this.onQuery,
    required this.row,
  });

  final OrgListState<T> state;
  final OrgKeys empty;
  final ValueChanged<OrgQuery> onQuery;
  final Widget Function(T item) row;

  @override
  Widget build(BuildContext context) {
    if (state.loading) return const AppSkeleton.card();
    final failure = state.failure;
    if (failure != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineBanner(messageKey: failure.messageKey,
              variant: InlineBannerVariant.error),
          AppButton(OrgKeys.retry, onPressed: () => onQuery(state.query)),
        ],
      );
    }
    final result = state.result;
    if (result == null) return AppText(empty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (result.items.isEmpty) AppText(empty),
        for (final item in result.items) ...[
          row(item),
          context.ui.spacing.gap(AppSpacing.sm),
        ],
        _pagination(result),
      ],
    );
  }

  Widget _pagination(PaginatedResult<T> result) => AppPaginationBar(
    page: result.currentPage,
    pageSize: state.query.pageSize,
    totalCount: result.totalCount,
    shownCount: result.items.length,
    onPageChanged: (page) => onQuery(state.query.copyWith(page: page)),
    onPageSizeChanged: (size) =>
        onQuery(state.query.copyWith(page: 1, pageSize: size)),
  );
}
