import 'product_print_data.dart';
import 'product_print_selection.dart';

abstract interface class ProductPrintRepository {
  Future<ProductPrintData> load({
    required List<int> variantIds,
    required ProductPrintSelection selection,
  });
}
