import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import '../../domain/purchase_invoice_print_data.dart';
import '../../domain/purchase_invoice_print_repository.dart';
import '../printing/purchase_invoice_print_composer.dart';

class PurchasePrintState extends Equatable {
  const PurchasePrintState({this.data, this.busy = false, this.failure, this.outcome});
  final PurchaseInvoicePrintData? data;
  final bool busy;
  final Failure? failure;
  final PrintDocumentOutcome? outcome;
  @override
  List<Object?> get props => [data,busy,failure,outcome];
}

class PurchaseInvoicePrintCubit extends Cubit<PurchasePrintState> {
  PurchaseInvoicePrintCubit(this.repository,this.service) : super(const PurchasePrintState());
  final PurchaseInvoicePrintRepository repository;
  final PrintDocumentService service;
  Future<void> load(int id, [List<int> currencyIds = const []]) async {
    if (isClosed || state.busy) return;
    emit(PurchasePrintState(data: state.data, busy: true));
    final result = await repository.load(id,currencyIds);
    if (isClosed) return;
    result.fold(
      (failure) => emit(PurchasePrintState(data:state.data,failure:failure)),
      (data) => emit(PurchasePrintState(data:data)),
    );
  }
  Future<void> print({required String title, required String missingRate, required String unknownRateTime}) async {
    final data = state.data;
    if (state.busy || data == null || state.failure != null || isClosed) return;
    emit(PurchasePrintState(data:data,busy:true));
    try {
      final composed = PurchaseInvoicePrintComposer.compose(data,title:title,missingRate:missingRate,unknownRateTime:unknownRateTime);
      final outcome = await service.print(composed);
      if (!isClosed) emit(PurchasePrintState(data:data,outcome:outcome));
    } on Object catch (_) {
      if (!isClosed) emit(PurchasePrintState(data:data,failure: const ServerFailure()));
    }
  }
}
