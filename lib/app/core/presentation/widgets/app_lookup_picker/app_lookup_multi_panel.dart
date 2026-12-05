part of 'app_lookup_picker.dart';

class AppLookupMultiPanel<T extends Object> extends StatefulWidget {
  const AppLookupMultiPanel({
    required this.options,
    required this.selectedItems,
    required this.selectedValues,
    required this.optionLabel,
    required this.optionSubtitle,
    required this.onQueryChanged,
    required this.filterLocally,
    required this.loading,
    required this.errorKey,
    required this.emptyKey,
    required this.maxSelected,
    required this.onRetry,
    required this.onCancel,
    required this.onDone,
  });

  final List<T> options;
  final List<T> selectedItems;
  final Set<T> selectedValues;
  final String Function(T) optionLabel;
  final String? Function(T)? optionSubtitle;
  final ValueChanged<String>? onQueryChanged;
  final bool filterLocally;
  final bool loading;
  final AppKey? errorKey;
  final AppKey emptyKey;
  final int? maxSelected;
  final VoidCallback? onRetry;
  final VoidCallback onCancel;
  final ValueChanged<Set<T>> onDone;

  @override
  State<AppLookupMultiPanel<T>> createState() => _AppLookupMultiPanelState<T>();
}

class _AppLookupMultiPanelState<T extends Object>
    extends State<AppLookupMultiPanel<T>> {
  late final TextEditingController _search = TextEditingController();
  late final Set<T> _draft = {...widget.selectedValues};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final selected = <T>[
      ...widget.selectedItems.where(_draft.contains),
      ...widget.options.where(_draft.contains),
    ].toSet().toList(growable: false);
    final unselected = widget.options
        .where((item) {
          if (_draft.contains(item)) return false;
          if (!widget.filterLocally || query.isEmpty) return true;
          return widget.optionLabel(item).toLowerCase().contains(query) ||
              (widget.optionSubtitle
                      ?.call(item)
                      ?.toLowerCase()
                      .contains(query) ??
                  false);
        })
        .toList(growable: false);
    final items = [...selected, ...unselected];

    return Padding(
      padding: context.ui.padding.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppText.raw(
                  '${CatalogUiKeys.selected.tr(context: context)}: ${_draft.length}${widget.maxSelected == null ? '' : ' / ${widget.maxSelected}'}',
                  type: AppTextType.titleSmall,
                ),
              ),
              AppButton(
                CatalogUiKeys.clearAll,
                size: AppButtonSize.small,
                variant: AppButtonVariant.text,
                onPressed: _draft.isEmpty ? null : () => setState(_draft.clear),
              ),
            ],
          ),
          SizedBox(height: context.ui.spacing.sm),
          AppTextField(
            controller: _search,
            labelKey: CatalogUiKeys.search,
            prefixIcon: AppIcons.search,
            onChanged: (value) {
              widget.onQueryChanged?.call(value);
              setState(() {});
            },
          ),
          SizedBox(height: context.ui.spacing.sm),
          if (widget.errorKey != null) ...[
            InlineBanner(
              messageKey: widget.errorKey!,
              variant: InlineBannerVariant.error,
            ),
            if (widget.onRetry != null)
              AppButton(
                CatalogUiKeys.retry,
                size: AppButtonSize.small,
                variant: AppButtonVariant.outlined,
                onPressed: widget.onRetry,
              ),
          ],
          if (widget.loading) const AppSkeleton.block(),
          Flexible(
            fit: FlexFit.loose,
            child: items.isEmpty
                ? Center(child: AppText(widget.emptyKey))
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final isSelected = _draft.contains(item);
                      final limit = widget.maxSelected;
                      final disabled =
                          !isSelected &&
                          limit != null &&
                          _draft.length >= limit;
                      return CheckboxListTile(
                        value: isSelected,
                        onChanged: disabled
                            ? null
                            : (value) => setState(() {
                                if (value ?? false)
                                  _draft.add(item);
                                else
                                  _draft.remove(item);
                              }),
                        title: AppText.raw(widget.optionLabel(item)),
                        subtitle: widget.optionSubtitle?.call(item) == null
                            ? null
                            : AppText.raw(widget.optionSubtitle!(item)!),
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                      );
                    },
                  ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                CatalogUiKeys.cancel,
                size: AppButtonSize.small,
                variant: AppButtonVariant.text,
                onPressed: widget.onCancel,
              ),
              SizedBox(width: context.ui.spacing.sm),
              AppButton(
                CatalogUiKeys.done,
                size: AppButtonSize.small,
                onPressed: () => widget.onDone(_draft),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
