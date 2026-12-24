import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';
import '../../domain/entities/product.dart';
import 'product_identity.dart';

/// The grid tile stays closed; this bounded surface owns disclosure scrolling.
class ProductGridExpansionPanel extends StatelessWidget {
  const ProductGridExpansionPanel({
    super.key,
    required this.product,
    required this.child,
    required this.onClose,
  });

  final Product product;
  final Widget child;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => AppDetailsPanel(
    width: double.infinity,
    outline: true,
    titleKey: ProductTaskKeys.expandVariants,
    closeLabelKey: WorkPanelKeys.close,
    onClose: onClose,
    header: ProductIdentity(product),
    flexibleBody: true,
    child: SingleChildScrollView(primary: false, child: child),
  );
}
