import 'package:accounting_software/app/core/contracts/quick_create/quick_create_keys.dart';

class QuickCreateExtraFieldSpec {
  const QuickCreateExtraFieldSpec({
    required this.key,
    required this.labelKey,
    this.required = false,
  });

  final String key;
  final String labelKey;
  final bool required;
}

/// Central metadata for one owner-approved quick-create contract.
class QuickCreateSpec {
  const QuickCreateSpec({
    required this.key,
    required this.titleKey,
    required this.nameLabelKey,
    required this.codeLabelKey,
    this.extraFields = const [],
  });

  final String key;
  final String titleKey;
  final String nameLabelKey;
  final String codeLabelKey;
  final List<QuickCreateExtraFieldSpec> extraFields;
}

abstract final class QuickCreateSpecs {
  static const brand = QuickCreateSpec(
    key: QuickCreateKeys.brand,
    titleKey: 'quickcreatedialog.brandTitle',
    nameLabelKey: 'quickcreatedialog.brandName',
    codeLabelKey: 'quickcreatedialog.code',
  );

  static const productType = QuickCreateSpec(
    key: QuickCreateKeys.productType,
    titleKey: 'quickcreatedialog.productTypeTitle',
    nameLabelKey: 'producttypes.nameLabel',
    codeLabelKey: 'producttypes.codeLabel',
  );

  /// Every enabled specification; keep this list in sync when adding one.
  static const values = <QuickCreateSpec>[brand, productType];
}
