import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

export 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
export 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';

ProductHeaderSection ensureProductDetailsHeader(ProductDetailsScope scope) =>
    BasicSections.ensure(scope).header;
