import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../../domain/purchase_invoice_access.dart';
import '../../domain/purchase_invoice_form.dart';
import '../../domain/purchase_invoice_reference_data.dart';
import '../../domain/purchase_invoice_reference_repository.dart';
import '../../domain/purchase_invoice_save_failure.dart';
import '../../domain/purchase_invoices_repository.dart';
import '../localization/purchase_entry_keys.dart';
import '../localization/purchasing_invoice_keys.dart';
import 'purchase_invoice_form_stash.dart';
import 'purchase_invoice_form_state.dart';

/// Builds a new purchase invoice, or edits a saved draft, then writes the
/// header and all lines in one repository call.
class PurchaseInvoiceFormCubit extends Cubit<PurchaseInvoiceFormState> {
  PurchaseInvoiceFormCubit({
    required PurchaseInvoicesRepository invoices,
    required PurchaseInvoiceReferenceRepository references,
    required PurchaseInvoiceFormStash stash,
    required AccessSnapshot? Function() readAccess,
    DateTime Function()? today,
  }) : _invoices = invoices,
       _references = references,
       _stash = stash,
       _readAccess = readAccess,
       _today = today ?? DateTime.now,
       super(const PurchaseInvoiceFormLoading());

  final PurchaseInvoicesRepository _invoices;
  final PurchaseInvoiceReferenceRepository _references;
  final PurchaseInvoiceFormStash _stash;
  final AccessSnapshot? Function() _readAccess;
  final DateTime Function() _today;
  int _rateRequest = 0;
  int _supplierRequest = 0;

  PurchaseInvoiceFormReady? get _ready {
    final current = state;
    return current is PurchaseInvoiceFormReady && !current.saving
        ? current
        : null;
  }

  Future<void> start(int? invoiceId) async {
    final access = _readAccess();
    if (!PurchaseInvoiceAccess.can(
      access,
      PurchaseInvoiceAccess.costsPermission,
    )) {
      emit(const PurchaseInvoiceFormUnavailable(PurchaseEntryKeys.needCosts));
      return;
    }
    final branches = [
      for (final branch in access!.branches)
        if (_canCreate(branch.id)) branch.id,
    ];
    if (branches.isEmpty) {
      _denied();
      return;
    }
    if (invoiceId != null) return _load(invoiceId);

    final kept = _stash.take(access.userId);
    if (kept != null && branches.contains(kept.form.branchId)) {
      emit(kept);
      return;
    }
    final base = await _references.baseCurrency();
    if (isClosed) return;
    final currency = base.fold((_) => null, (value) => value);
    final now = _today();
    emit(
      PurchaseInvoiceFormReady(
        baseCurrency: currency,
        form: PurchaseInvoiceForm(
          branchId: branches.first,
          invoiceDate: DateTime(now.year, now.month, now.day),
          currency: currency,
          exchangeRate: currency == null ? '' : '1',
          warehouseId: _onlyWarehouse(branches.first),
        ),
      ),
    );
  }

  Future<void> _load(int id) async {
    final result = await _invoices.getInvoice(id);
    if (isClosed) return;
    result.fold(
      (_) => emit(
        const PurchaseInvoiceFormUnavailable(
          PurchasingInvoiceKeys.detailLoadFailed,
        ),
      ),
      (invoice) {
        final allowed = PurchaseInvoiceAccess.receivingWarehouseIds(
          _readAccess(),
        );
        if (!invoice.isDraft ||
            !_canCreate(invoice.branchId) ||
            invoice.currency == null ||
            invoice.items.any(
              (item) =>
                  item.unitCost == null || !allowed.contains(item.warehouseId),
            )) {
          _denied();
          return;
        }
        emit(
          PurchaseInvoiceFormReady(
            form: PurchaseInvoiceForm.fromInvoice(invoice),
            baseCurrency: invoice.baseCurrency,
          ),
        );
      },
    );
    if (_ready != null) await _refreshRate(applyRate: false);
  }

  /// Applies a user edit.
  void change(PurchaseInvoiceForm Function(PurchaseInvoiceForm) edit) {
    final current = _ready;
    if (current == null || current.blocked) return;
    emit(
      current.copyWith(
        form: edit(current.form),
        dirty: true,
        messageKey: () => null,
      ),
    );
  }

  Future<void> selectSupplier(PurchaseSupplierOption supplier) async {
    change(
      (form) =>
          form.copyWith(supplierId: supplier.id, supplierName: supplier.name),
    );
    final request = ++_supplierRequest;
    final result = await _invoices.getSupplierDefaults(supplier.id);
    if (isClosed || request != _supplierRequest) return;
    final defaults = result.fold((_) => null, (value) => value);
    if (defaults == null) return;
    change(
      (form) =>
          form.copyWith(dueDate: () => defaults.dueDateFor(form.invoiceDate)),
    );
    final currencyId = defaults.currencyId;
    // Saved costs are in the current currency: never switch under them.
    if (currencyId == null || (_ready?.form.lines.isNotEmpty ?? true)) return;
    var page = 1;
    while (true) {
      final found = await _references.currencies(search: '', page: page);
      if (isClosed || request != _supplierRequest) return;
      final options = found.fold((_) => null, (value) => value);
      if (options == null) return;
      final match = options.items.where((item) => item.id == currencyId);
      if (match.isNotEmpty) return selectCurrency(match.first);
      if (page++ >= options.totalPages) return;
    }
  }

  Future<void> selectCurrency(PurchaseCurrencyOption currency) async {
    change((form) => form.copyWith(
      currency: currency,
      exchangeRate: '',
      exchangeRateReason: '',
    ));
    final latest = _ready;
    if (latest != null) {
      emit(latest.copyWith(
        manualRate: false,
        fxQuote: () => null,
        fxLoading: false,
      ));
    }
    await _refreshRate();
  }

  /// Enables a controlled override against the current approved quote.
  Future<void> setManualRate(bool manual) async {
    final current = _ready;
    if (current == null ||
        current.blocked ||
        current.fxQuote == null ||
        current.isBaseCurrency ||
        !PurchaseInvoiceAccess.can(
          _readAccess(),
          PurchaseInvoiceAccess.manualFxPermission,
        )) {
      return;
    }
    emit(current.copyWith(manualRate: manual, messageKey: () => null));
    if (!manual) {
      final quote = current.fxQuote!;
      change((form) => form.copyWith(
        exchangeRate: quote.rate.toString(),
        exchangeRateReason: '',
      ));
    }
  }

  Future<void> selectDate(DateTime date) async {
    final keepManual = _ready?.manualRate ?? false;
    change((form) {
      final terms = form.dueDate?.difference(form.invoiceDate).inDays;
      return form.copyWith(
        invoiceDate: date,
        exchangeRate: keepManual ? form.exchangeRate : '',
        exchangeRateReason: keepManual ? form.exchangeRateReason : '',
        dueDate: () => terms == null
            ? null
            : DateTime(date.year, date.month, date.day + terms),
      );
    });
    await _refreshRate(applyRate: !keepManual);
  }

  Future<void> _refreshRate({bool applyRate = true}) async {
    final current = _ready;
    if (current == null) return;
    final request = ++_rateRequest;
    final from = current.form.currency;
    final to = current.baseCurrency;
    if (from == null || to == null) return;

    if (from.id == to.id) {
      emit(
        current.copyWith(
          form: applyRate
              ? current.form.copyWith(
                  exchangeRate: '1',
                  exchangeRateReason: '',
                )
              : current.form,
          fxQuote: () => null,
          fxLoading: false,
          manualRate: false,
          messageKey: () => null,
        ),
      );
      return;
    }

    emit(
      current.copyWith(
        form: applyRate
            ? current.form.copyWith(
                exchangeRate: '',
                exchangeRateReason: '',
              )
            : current.form,
        fxQuote: () => null,
        fxLoading: true,
        manualRate: applyRate ? false : current.manualRate,
        messageKey: () => null,
      ),
    );
    final result = await _invoices.getLatestApprovedRate(
      fromCurrencyId: from.id,
      toCurrencyId: to.id,
      branchId: current.form.branchId,
      onDate: current.form.invoiceDate,
    );
    if (isClosed || request != _rateRequest) return;
    final latest = _ready;
    if (latest == null) return;
    result.fold(
      (_) => emit(
        latest.copyWith(
          form: applyRate
              ? latest.form.copyWith(
                  exchangeRate: '',
                  exchangeRateReason: '',
                )
              : latest.form,
          fxQuote: () => null,
          fxLoading: false,
          manualRate: applyRate
              ? false
              : latest.form.exchangeRateReason.trim().isNotEmpty,
          messageKey: () => PurchaseEntryKeys.noRate,
        ),
      ),
      (quote) {
        final savedRate = Decimal.tryParse(latest.form.exchangeRate.trim());
        final isManual = !applyRate &&
            (latest.form.exchangeRateReason.trim().isNotEmpty ||
                (savedRate != null && savedRate != quote.rate));
        emit(
          latest.copyWith(
            form: applyRate
                ? latest.form.copyWith(
                    exchangeRate: quote.rate.toString(),
                    exchangeRateReason: '',
                  )
                : latest.form,
            fxQuote: () => quote,
            fxLoading: false,
            manualRate: isManual,
            messageKey: () => null,
          ),
        );
      },
    );
  }

  /// Selects the only allowed receiving warehouse when a branch has one.
  int? _onlyWarehouse(int branchId) {
    final access = _readAccess();
    final allowed = PurchaseInvoiceAccess.receivingWarehouseIds(access);
    final ids = [
      for (final warehouse in access?.warehouses ?? const <AccessWarehouse>[])
        if (allowed.contains(warehouse.id) &&
            (warehouse.branchId == null || warehouse.branchId == branchId))
          warehouse.id,
    ];
    return ids.length == 1 ? ids.single : null;
  }

  /// Returns the saved invoice id, or null when nothing can be opened.
  Future<int?> save() async {
    final current = _ready;
    final draft = current?.form.toDraft(
      baseCurrencyId: current.baseCurrency?.id,
      approvedRate: current.fxQuote,
    );
    if (current == null || current.blocked || current.fxLoading || draft == null) {
      return null;
    }
    final allowed = PurchaseInvoiceAccess.receivingWarehouseIds(_readAccess());
    if (!_canCreate(draft.branchId) ||
        draft.lines.any((line) => !allowed.contains(line.warehouseId))) {
      emit(
        current.copyWith(
          messageKey: () => const PermissionFailure().messageKey,
        ),
      );
      return null;
    }
    emit(current.copyWith(saving: true, messageKey: () => null));
    final id = current.form.invoiceId;
    final result = id == null
        ? await _invoices.createDraft(draft)
        : await _invoices.updateDraft(id, draft);
    if (isClosed) return null;
    return result.fold(
      (failure) {
        final unsure = failure is PurchaseInvoiceSaveFailure;
        emit(
          current.copyWith(
            blocked: unsure,
            dirty: !unsure,
            messageKey: () => unsure
                ? PurchasingInvoiceKeys.saveNeedsReload
                : failure.messageKey,
          ),
        );
        return unsure ? failure.invoiceId : null;
      },
      (invoice) {
        final userId = _readAccess()?.userId;
        if (userId != null) _stash.take(userId);
        emit(current.copyWith(saving: false, dirty: false));
        return invoice.id;
      },
    );
  }

  /// Keeps a new invoice before leaving to create a product or supplier.
  bool stashNew() {
    final current = _ready;
    final userId = _readAccess()?.userId;
    if (current == null || userId == null || current.form.invoiceId != null) {
      return false;
    }
    _stash.keep(userId, current);
    emit(current.copyWith(dirty: false));
    return true;
  }

  void _denied() => emit(
    const PurchaseInvoiceFormUnavailable(
      PurchasingInvoiceKeys.detailPermissionDenied,
    ),
  );

  bool _canCreate(int branchId) => PurchaseInvoiceAccess.canOperate(
    _readAccess(),
    branchId,
    PurchaseInvoiceAccess.createPermission,
  );
}
