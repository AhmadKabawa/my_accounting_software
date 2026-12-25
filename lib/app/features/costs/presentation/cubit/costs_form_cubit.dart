import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/costs/domain/cost_change_preview.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';
import 'package:accounting_software/app/features/costs/domain/cost_fx_quote.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';

enum CostsFormStatus { idle, loadingCurrencies, previewing, saving }

sealed class CostsFormEffect {
  const CostsFormEffect();
}

class CostsPreviewLoaded extends CostsFormEffect {
  const CostsPreviewLoaded(this.rows);
  final List<CostChangePreview> rows;
}

class CostsFormFailed extends CostsFormEffect {
  const CostsFormFailed(this.failure);
  final Failure failure;
}

class CostsSaved extends CostsFormEffect {
  const CostsSaved();
}

class CostsFormCubit extends BaseCubit<CostsFormStatus, CostsFormEffect> {
  CostsFormCubit(this._repository, {CostFxRepository? fxRepository})
    : _fxRepository = fxRepository,
      super(CostsFormStatus.idle);
  final CostFxRepository? _fxRepository;
  CostFxQuote? fxQuote;
  FxRateSelection? rateSelection;
  String rateReason = '';
  bool fxLoading = false;
  Failure? fxFailure;
  int? _quoteCurrencyId;

  bool get missingApprovedRate =>
      fxFailure?.messageKey == ErpErrorKeys.transferRateInvalid;

  CostFxQuote? get effectiveQuote {
    final selection = rateSelection;
    if (selection == null) return fxQuote;
    final quote = fxQuote;
    if (quote != null) return quote.selected(selection, rateReason);
    final currencyId = _quoteCurrencyId;
    return missingApprovedRate && currencyId != null
        ? CostFxQuote.withoutReference(currencyId, selection, rateReason)
        : null;
  }

  void selectRate(FxRateSelection selection) {
    rateSelection = selection;
    if (selection.side != FxRateSide.manual) rateReason = '';
  }

  int _quoteRequest = 0;

  bool get usesFxQuotes => _fxRepository != null;
  bool requiresQuote(int? currencyId) =>
      usesFxQuotes &&
      currencies.any(
        (currency) => currency.id == currencyId && !currency.isBase,
      );

  Future<void> loadQuote(int? currencyId) async {
    final request = ++_quoteRequest;
    fxQuote = null;
    fxFailure = null;
    _quoteCurrencyId = currencyId;
    rateSelection = null;
    rateReason = '';
    fxLoading = false;
    if (currencyId == null || !requiresQuote(currencyId)) return;
    fxLoading = true;
    final result = await _fxRepository!.load(currencyId);
    if (isClosed || request != _quoteRequest) return;
    fxLoading = false;
    result.fold((failure) => fxFailure = failure, (quote) {
      fxQuote = quote;
      if (quote.options case final rates?) {
        rateSelection = rates.approved(rates.defaultSide);
      }
    });
  }

  final CostsRepository _repository;
  List<CostChangePreview> preview = const [];
  Failure? previewFailure;
  List<int> modelVariantIds = const [];
  Failure? modelLookupFailure;
  List<CostCurrency> currencies = const [];
  Failure? currenciesFailure;

  Future<void> loadCurrencies() async {
    if (isClosed || state != CostsFormStatus.idle) return;
    emit(CostsFormStatus.loadingCurrencies);
    final result = await _repository.getActiveCurrencies();
    if (isClosed) return;
    result.fold((failure) => currenciesFailure = failure, (rows) {
      currencies = rows;
      currenciesFailure = null;
    });
    emit(CostsFormStatus.idle);
  }

  Future<void> loadModelVariants(int productId) async {
    final result = await _repository.getProductVariantIds(productId);
    if (isClosed) return;
    result.fold((failure) => modelLookupFailure = failure, (ids) {
      modelVariantIds = ids;
      modelLookupFailure = null;
    });
    if (state == CostsFormStatus.idle) emit(CostsFormStatus.idle);
  }

  Future<void> previewModel(String cost) =>
      previewChange(modelVariantIds, cost);

  void clearPreview() {
    preview = const [];
    previewFailure = null;
  }

  Future<void> previewChange(List<int> ids, String cost) async {
    if (state != CostsFormStatus.idle || ids.isEmpty) return;
    emit(CostsFormStatus.previewing);
    final result = await _repository.previewChange(
      variantIds: ids,
      newCost: cost,
    );
    if (isClosed) return;
    result.fold(
      (failure) {
        previewFailure = failure;
        emitEffect(CostsFormFailed(failure));
      },
      (rows) {
        previewFailure = null;
        preview = rows;
        emitEffect(CostsPreviewLoaded(rows));
      },
    );
    if (!isClosed) emit(CostsFormStatus.idle);
  }

  Future<void> saveVariant({
    required int variantId,
    required String cost,
    required int currencyId,
    required String reason,
  }) async {
    if (state != CostsFormStatus.idle) return;
    final quote = effectiveQuote;
    if (requiresQuote(currencyId) && quote?.currencyId != currencyId) {
      emitEffect(const CostsFormFailed(ValidationFailure()));
      return;
    }
    emit(CostsFormStatus.saving);
    final result =
        quote != null && quote.currencyId == currencyId && _fxRepository != null
        ? await _fxRepository.save(
            id: variantId,
            model: false,
            cost: cost,
            reason: reason,
            quote: quote,
          )
        : await _repository.setVariantCost(
            variantId: variantId,
            cost: cost,
            currencyId: currencyId,
            reason: reason,
          );
    if (isClosed) return;
    result.fold(
      (failure) => emitEffect(CostsFormFailed(failure)),
      (_) => emitEffect(const CostsSaved()),
    );
    if (!isClosed) emit(CostsFormStatus.idle);
  }

  Future<void> saveModel({
    required int productId,
    required String cost,
    required int currencyId,
    required String reason,
  }) async {
    if (state != CostsFormStatus.idle) return;
    final quote = effectiveQuote;
    if (requiresQuote(currencyId) && quote?.currencyId != currencyId) {
      emitEffect(const CostsFormFailed(ValidationFailure()));
      return;
    }
    emit(CostsFormStatus.saving);
    final result =
        quote != null && quote.currencyId == currencyId && _fxRepository != null
        ? await _fxRepository.save(
            id: productId,
            model: true,
            cost: cost,
            reason: reason,
            quote: quote,
          )
        : await _repository.setModelCost(
            productId: productId,
            cost: cost,
            currencyId: currencyId,
            reason: reason,
          );
    if (isClosed) return;
    result.fold(
      (failure) => emitEffect(CostsFormFailed(failure)),
      (_) => emitEffect(const CostsSaved()),
    );
    if (!isClosed) emit(CostsFormStatus.idle);
  }
}
