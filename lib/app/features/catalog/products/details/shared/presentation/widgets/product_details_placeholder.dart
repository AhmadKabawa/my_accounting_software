import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';

/// Honest, non-interactive placeholder used until its owning prompt implements
/// the block. It deliberately contains no action or implied capability.
class ProductDetailsPlaceholder extends StatelessWidget {
  const ProductDetailsPlaceholder({
    super.key,
    required this.titleKey,
    required this.descriptionKey,
  });

  final AppKey titleKey;
  final AppKey descriptionKey;

  @override
  Widget build(BuildContext context) => AppEmptyState(
    icon: AppIcons.info,
    titleKey: titleKey,
    descriptionKey: descriptionKey,
    compact: true,
  );
}
