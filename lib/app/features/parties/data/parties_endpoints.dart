import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';

abstract final class PartiesEndpoints {
  static const savePartyRole = AppEndpoint('/rest/v1/rpc/save_party_role');
  static const parties = AppEndpoint('/rest/v1/parties');
  static const suppliers = AppEndpoint('/rest/v1/suppliers');
  static const customers = AppEndpoint('/rest/v1/customers');
  static const addresses = AppEndpoint('/rest/v1/customer_addresses');
  static const notes = AppEndpoint('/rest/v1/supplier_notes');
  static const balances = AppEndpoint('/rest/v1/v_party_balances');
  static const currencies = AppEndpoint('/rest/v1/currencies');
  static const priceLists = AppEndpoint('/rest/v1/price_lists');
  static const invoices = AppEndpoint('/rest/v1/purchase_invoices');

  static AppEndpoint role(PartyKind kind) => switch (kind) {
    PartyKind.supplier => suppliers,
    PartyKind.customer => customers,
  };
}
