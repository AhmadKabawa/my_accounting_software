import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import '../domain/payroll_query.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/finance/payroll/data/payroll_remote.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll.dart';

class PayrollState extends Equatable {
  const PayrollState({this.month, this.data, this.error});
  final DateTime? month;
  final PayrollData? data;
  final AppKey? error;
  @override
  List<Object?> get props => [month, data, error];
}

class PayrollEditorCubit extends Cubit<PayrollState> {
  PayrollEditorCubit(this.remote, this.branch) : super(const PayrollState());
  final PayrollRemote remote;
  final int branch;
  int _load = 0;
  bool _busy = false;

  Future<void> read(DateTime? date, {int? employee}) async {
    final month = date == null ? null : DateTime(date.year, date.month);
    final load = ++_load;
    emit(PayrollState(month: month));
    final result = employee == null
        ? await remote.read(branch, month)
        : await remote.page(
            branch,
            PayrollQuery(month: month, employee: employee),
          );
    if (isClosed || load != _load) return;
    result.when(
      success: (data) => emit(PayrollState(month: data.month, data: data)),
      failure: (error) => emit(
        PayrollState(
          month: month,
          error: ExceptionMapper.map(error).messageKey,
        ),
      ),
    );
  }

  Future<AppKey?> submit(Future<ApiResult<int>> Function() action) async {
    if (_busy || isClosed) return ErrorKeys.validation;
    _busy = true;
    try {
      final result = await action();
      return result.when(
        success: (_) => null,
        failure: (error) => ExceptionMapper.map(error).messageKey,
      );
    } finally {
      _busy = false;
    }
  }
}
