import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/payments/data/models/payment_voucher_model.dart';
import 'package:accounting_software/app/features/finance/payments/domain/advance_application_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_list_query.dart';
abstract interface class PaymentVouchersRemoteDataSource {
 Future<ApiResult<PaginatedResult<PaymentVoucherModel>>> getVouchers(PaymentVoucherListQuery q);
 Future<ApiResult<PaymentVoucherModel>> getVoucher(int id);
 Future<ApiResult<List<OpenPaymentDocument>>> getOpenDocuments({required int partyId,required int branchId,int? currencyId});
 Future<ApiResult<PaymentVoucherModel>> createDraft(PaymentVoucherDraft d);
 Future<ApiResult<PaymentVoucherModel>> updateDraft(int id,PaymentVoucherDraft d);
 Future<ApiResult<Unit>> deleteDraft(int id);
 Future<ApiResult<Map<String,dynamic>>> postPayment(int id);
 Future<ApiResult<Map<String,dynamic>>> reversePayment(int id,String reason);
 Future<ApiResult<Map<String,dynamic>>> applyAdvance(AdvanceApplicationDraft d);
}
