import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/finance/payments/data/datasources/payment_vouchers_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_list_query.dart';
import 'package:accounting_software/app/features/finance/payments/data/repositories/payment_vouchers_repository_impl.dart';
import 'package:accounting_software/app/features/finance/payments/data/datasources/payment_vouchers_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/payments/data/models/payment_voucher_model.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'payment_fixture.dart';

class Remote extends Fake implements PaymentVouchersRemoteDataSource {
  @override
  Future<ApiResult<PaymentVoucherModel>> getVoucher(int id) async =>
      ApiSuccess(PaymentVoucherModel(voucher));
}

void main() {
  test('voucher sort uses server keys with a stable tie break', () {
    const query = PaymentVoucherListQuery();
    expect(paymentVoucherOrder(query), 'payment_date.desc,id.desc');
    expect(
      paymentVoucherOrder(
        query.copyWith(sort: PaymentVoucherSort.reference, ascending: true),
      ),
      'reference_number.asc.nullslast,id.desc',
    );
    expect(
      paymentVoucherOrder(query.copyWith(sort: PaymentVoucherSort.type)),
      'payment_type.desc,id.desc',
    );
    expect(
      paymentVoucherOrder(
        query.copyWith(sort: PaymentVoucherSort.status, ascending: true),
      ),
      'status.asc,id.desc',
    );
  });

  test(
    'repository preserves the voucher and the currency of every line',
    () async {
      final r = await PaymentVouchersRepositoryImpl(Remote()).getVoucher(5);
      expect(r.fold((f) => throw f, (v) => v.lines.single.currencyCode), 'USD');
    },
  );
}
