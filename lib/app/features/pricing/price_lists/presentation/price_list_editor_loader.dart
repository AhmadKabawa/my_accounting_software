import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

/// Shows the dialog shell immediately and loads the currencies inside it.
class PriceListEditorLoader extends StatefulWidget {
  const PriceListEditorLoader({
    super.key,
    required this.repository,
    this.item,
    this.duplicate = false,
  });

  final PricingRepository repository;
  final PriceList? item;
  final bool duplicate;

  @override
  State<PriceListEditorLoader> createState() => _PriceListEditorLoaderState();
}

class _PriceListEditorLoaderState extends State<PriceListEditorLoader> {
  List<PricingLookupOption>? _currencies;
  AppKey? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await widget.repository.getLookup('currencies');
    if (!mounted) return;
    setState(() {
      result.fold(
        (failure) => _error = failure.messageKey,
        (rows) => _currencies = rows.toList(),
      );
    });
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final currencies = _currencies;
    final item = widget.item;
    if (currencies != null) {
      return PriceListEditorDialog(
        item: widget.duplicate ? null : item,
        seed: widget.duplicate ? item : null,
        duplicate: widget.duplicate,
        currencies: currencies,
      );
    }
    final title = widget.duplicate
        ? PricingKeys.duplicateList
        : item == null
        ? PricingKeys.addList
        : PricingKeys.editList;
    return AppFormDialog(
      titleKey: title,
      subtitleKey: PricingKeys.subtitle,
      saveEnabled: false,
      onSave: () async {},
      child: Padding(
        padding: context.ui.padding.symmetric(vertical: AppSpacing.lg),
        child: _error == null
            ? const Center(child: AppLoadingIndicator())
            : Column(
                spacing: context.ui.spacing.md,
                children: [
                  InlineBanner(
                    messageKey: _error!,
                    variant: InlineBannerVariant.error,
                  ),
                  AppButton(CommonKeys.retry, onPressed: _retry),
                ],
              ),
      ),
    );
  }
}
