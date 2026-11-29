import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class OptionSetsEndpoint {
  static const collection = AppEndpoint('/rest/v1/option_sets');
  static const optionsCollection = AppEndpoint('/rest/v1/options');
  static const baseSelect = 'id,name,code,selection_type,is_active';
  static const select =
      'id,name,code,selection_type,is_active,options!options_option_set_id_fkey(count),attributes!attributes_option_set_id_fkey(count),product_type_option_sets!product_type_option_sets_option_set_id_fkey(count),product_option_values!product_option_values_option_set_id_fkey(count),variant_option_values!variant_option_values_option_set_id_fkey(count)';
  static const optionsSelect = 'id,name,code,sort_order,is_active';
}
