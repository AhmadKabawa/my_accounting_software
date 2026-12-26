import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class PaymentVouchersEndpoint {
  static const vouchers = AppEndpoint('/rest/v1/payments');
  static const lines = AppEndpoint('/rest/v1/payment_lines');
  static const allocations = AppEndpoint('/rest/v1/payment_allocations');
  static const openDocuments = AppEndpoint('/rest/v1/v_open_documents');
  static const partyBalances = AppEndpoint('/rest/v1/v_party_balances');
  static const branchPartyBalances = AppEndpoint(
    '/rest/v1/v_party_balances_by_branch',
  );
  static const financialAccounts = AppEndpoint('/rest/v1/financial_accounts');
  static const currencies = AppEndpoint('/rest/v1/currencies');
  static const exchangeRates = AppEndpoint('/rest/v1/exchange_rates');
  static const fxRate = AppEndpoint('/rest/v1/rpc/fx_quote');
  static const postPayment = AppEndpoint('/rest/v1/rpc/post_payment');
  static const reversePayment = AppEndpoint('/rest/v1/rpc/reverse_payment');
  static const applyAdvance = AppEndpoint('/rest/v1/rpc/apply_advance');
  static const lineSelect =
      'payment_lines(id,payment_id,account:financial_accounts(name),currency:currencies(code,decimal_places),financial_account_id,currency_id,amount,direction,line_type,payment_method,exchange_rate,fx_quote,fx_side,reference_number,notes)';
  static const listSelect =
      'id,reason_id,branch:branches(name),party_id,branch_id,payment_type,payment_context,status,payment_date,reference_number,reversal_of_payment_id,notes,party:parties(name),$lineSelect';
  static const detailSelect =
      'id,reason_id,branch:branches(name),party_id,branch_id,payment_type,payment_context,status,payment_date,reference_number,reversal_of_payment_id,notes,party:parties(name),$lineSelect,payment_allocations(id,payment_id,payment_line_id,party_id,purchase_invoice_id,sale_id,purchase_return_id,sales_return_id,debt_currency_id,source_currency_id,settled_amount,source_amount,exchange_rate,allocation_type)';
}
