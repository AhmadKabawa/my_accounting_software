import '../../domain/purchase_supplier_defaults.dart';
import 'package:accounting_software/app/core/contracts/purchasing/purchase_proposal.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../../domain/purchase_invoice.dart';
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

part 'purchase_invoice_rates.dart';

/// Builds a new purchase invoice, or edits a saved draft, then writes the
/// header and all lines in one repository call.
class PurchaseInvoiceFormCubit extends Cubit<PurchaseInvoiceFormState>
    with _PurchaseInvoiceRates {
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

  @override
  final PurchaseInvoicesRepository _invoices;
  final PurchaseInvoiceReferenceRepository _references;
  final PurchaseInvoiceFormStash _stash;
  @override
  final AccessSnapshot? Function() _readAccess;
  final DateTime Function() _today;
  int _supplierRequest = 0;
  bool _copying = false;
  String? _copyFrom;
  PurchaseProposal? _proposal;
  PurchaseInvoice? _savedInvoice;

  @override
  PurchaseInvoiceFormReady? get _ready {
    final current = state;
    return current is PurchaseInvoiceFormReady && !current.saving
        ? current
        : null;
  }

  Future<void> start(
    int? invoiceId, {
    PurchaseProposal? proposal,
    int? preferredBranch,
    String? copyFrom,
  }) async {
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
    _copyFrom = copyFrom;
    _proposal = proposal;
    _copying = copyFrom != null;
    final kept = _stash.take(
      access.userId,
      invoiceId: invoiceId,
      copyFrom: copyFrom,
      proposal: proposal,
    );
    final draft = kept?.state;
    final resumable =
        draft != null &&
            branches.contains(draft.form.branchId) &&
            _canResume(draft.form, access)
        ? draft
        : null;
    if (invoiceId != null) {
      return _load(
        invoiceId,
        retained: resumable,
        original: kept?.savedInvoice,
      );
    }
    if (resumable != null) {
      emit(resumable);
      if (resumable.fxLoading) await _refreshRate(applyRate: false);
      return;
    }
    if (copyFrom != null) {
      final branch = branches.contains(preferredBranch)
          ? preferredBranch!
          : branches.first;
      return _loadCopy(int.tryParse(copyFrom), branch, access);
    }

    final receiving = proposal == null
        ? null
        : access.warehouses
              .where((warehouse) => warehouse.id == proposal.warehouseId)
              .firstOrNull;
    final branch =
        receiving?.branchId ??
        (branches.contains(preferredBranch)
            ? preferredBranch!
            : branches.first);
    if (proposal != null &&
        (receiving == null ||
            !branches.contains(branch) ||
            !PurchaseInvoiceAccess.receivingWarehouseIds(
              access,
            ).contains(proposal.warehouseId) ||
            proposal.lines.isEmpty ||
            proposal.lines.any(
              (line) =>
                  line.quantity <= Decimal.zero ||
                  line.quantity.scale > 4 ||
                  line.variantId <= 0 ||
                  line.productId <= 0,
            ) ||
            proposal.lines.map((line) => line.variantId).toSet().length !=
                proposal.lines.length)) {
      _denied();
      return;
    }
    final base = await _references.baseCurrency();
    if (isClosed) return;
    if (_readAccess() != access) {
      _denied();
      return;
    }
    final currency = base.fold((_) => null, (value) => value);
    final now = _today();
    emit(
      PurchaseInvoiceFormReady(
        baseCurrency: currency,
        dirty: proposal != null,
        form: PurchaseInvoiceForm(
          branchId: proposal == null ? branches.first : branch,
          invoiceDate: DateTime(now.year, now.month, now.day),
          currency: currency,
          exchangeRate: currency == null ? '' : '1',
          warehouseId: proposal?.warehouseId ?? _onlyWarehouse(branches.first),
          lines: [
            if (proposal != null)
              for (final line in proposal.lines)
                PurchaseFormLine(
                  productId: line.productId,
                  productName: line.product,
                  variantLabel: line.variant.isEmpty ? line.sku : line.variant,
                  variantId: line.variantId,
                  warehouseId: proposal.warehouseId,
                  quantity: line.quantity,
                  unitCost: Decimal.zero,
                  needsCost: true,
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadCopy(int? id, int branch, AccessSnapshot access) async {
    const unavailable = PurchaseInvoiceFormUnavailable(
      PurchasingInvoiceKeys.copyLinesUnavailable,
    );
    if (id == null || id <= 0) {
      emit(
        const PurchaseInvoiceFormUnavailable(
          PurchasingInvoiceKeys.detailNotFound,
        ),
      );
      return;
    }
    final result = await _invoices.getInvoice(id);
    if (isClosed) return;
    if (_readAccess() != access) {
      _denied();
      return;
    }
    final source = result.fold((failure) {
      emit(PurchaseInvoiceFormUnavailable(failure.messageKey));
      return null;
    }, (invoice) => invoice);
    if (source == null) return;
    if (!PurchaseInvoiceAccess.canView(access, source.branchId)) {
      _denied();
      return;
    }
    if ((!source.isPosted && !source.isDraft) || source.items.isEmpty) {
      emit(unavailable);
      return;
    }

    final warehouse = _onlyWarehouse(branch);
    final lines = <int, PurchaseFormLine>{};
    final variants = <int, Set<int>>{};
    for (final item in source.items) {
      final product = item.productId;
      if (product == null ||
          product <= 0 ||
          item.variantId <= 0 ||
          item.quantity <= Decimal.zero ||
          item.quantity.scale > 4) {
        emit(unavailable);
        return;
      }
      variants.putIfAbsent(product, () => {}).add(item.variantId);
      lines[item.variantId] = PurchaseFormLine(
        productId: product,
        productName: item.productName ?? item.sku ?? '',
        variantId: item.variantId,
        variantLabel: item.variantLabel ?? item.sku ?? '',
        warehouseId: warehouse ?? 0,
        quantity:
            (lines[item.variantId]?.quantity ?? Decimal.zero) + item.quantity,
        unitCost: Decimal.zero,
        needsCost: true,
      );
    }
    for (final entry in variants.entries) {
      final outstanding = entry.value;
      for (var page = 1; outstanding.isNotEmpty; page++) {
        final found = await _references.variants(
          search: '',
          page: page,
          productId: entry.key,
        );
        if (isClosed) return;
        if (_readAccess() != access) {
          _denied();
          return;
        }
        final choices = found.fold((failure) {
          emit(PurchaseInvoiceFormUnavailable(failure.messageKey));
          return null;
        }, (choices) => choices);
        if (choices == null) return;
        outstanding.removeAll(
          choices.items
              .where((item) => item.productId == entry.key)
              .map((item) => item.id),
        );
        if (outstanding.isNotEmpty &&
            (page >= choices.totalPages ||
                page != choices.currentPage ||
                choices.items.isEmpty)) {
          emit(unavailable);
          return;
        }
      }
    }
    final base = await _references.baseCurrency();
    if (isClosed) return;
    if (_readAccess() != access || !_canCreate(branch)) {
      _denied();
      return;
    }
    final currency = base.fold((failure) {
      emit(PurchaseInvoiceFormUnavailable(failure.messageKey));
      return null;
    }, (currency) => currency);
    if (currency == null) return;
    final now = _today();
    emit(
      PurchaseInvoiceFormReady(
        baseCurrency: currency,
        dirty: true,
        form: PurchaseInvoiceForm(
          branchId: branch,
          invoiceDate: DateTime(now.year, now.month, now.day),
          currency: currency,
          exchangeRate: '1',
          warehouseId: warehouse,
          lines: lines.values.toList(growable: false),
        ),
      ),
    );
  }

  bool _canResume(PurchaseInvoiceForm form, AccessSnapshot access) {
    final allowed = PurchaseInvoiceAccess.receivingWarehouseIds(access);
    final warehouse = form.warehouseId;
    return (warehouse == null || allowed.contains(warehouse)) &&
        form.lines.every(
          (line) =>
              (line.warehouseId == 0 && line.needsCost) ||
              allowed.contains(line.warehouseId),
        );
  }

  Future<void> _load(
    int id, {
    PurchaseInvoiceFormReady? retained,
    PurchaseInvoice? original,
  }) async {
    final access = _readAccess();
    final result = await _invoices.getInvoice(id);
    if (isClosed) return;
    if (access == null || _readAccess() != access) {
      _denied();
      return;
    }
    result.fold(
      (failure) {
        if (retained != null &&
            failure is! NotFoundFailure &&
            failure is! PermissionFailure &&
            failure is! UnauthorizedFailure) {
          _stash.keep(
            access.userId,
            retained,
            savedInvoice: original,
            copyFrom: _copyFrom,
            proposal: _proposal,
          );
        }
        emit(
          const PurchaseInvoiceFormUnavailable(
            PurchasingInvoiceKeys.detailLoadFailed,
          ),
        );
      },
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
        _savedInvoice = invoice;
        if (retained != null && _canResume(retained.form, access)) {
          emit(
            original == invoice
                ? retained
                : retained.copyWith(
                    blocked: true,
                    messageKey: () => PurchasingInvoiceKeys.saveNeedsReload,
                  ),
          );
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
    final current = _ready;
    if (current != null &&
        !current.blocked &&
        (retained == null || current != retained || current.fxLoading)) {
      await _refreshRate(applyRate: false);
    }
  }

  /// Applies a user edit.
  @override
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
      (form) => form.copyWith(
        supplierId: supplier.id,
        supplierName: supplier.name,
        dueDate: _copying
            ? () => PurchaseSupplierDefaults(
                supplierId: supplier.id,
                currencyId: supplier.defaultCurrencyId,
                paymentTermsDays: supplier.paymentTermsDays,
              ).dueDateFor(form.invoiceDate)
            : null,
      ),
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
    final unpriced = _ready?.form;
    if (currencyId == null ||
        unpriced == null ||
        (unpriced.lines.isNotEmpty &&
            (!_copying || unpriced.lines.any((line) => !line.needsCost)))) {
      return;
    }
    var page = 1;
    while (true) {
      final found = await _references.currencies(search: '', page: page);
      if (isClosed || request != _supplierRequest) return;
      final options = found.fold((_) => null, (value) => value);
      if (options == null) return;
      final match = options.items.where((item) => item.id == currencyId);
      if (match.isNotEmpty) {
        final latest = _ready?.form;
        if (latest == null ||
            latest.currency?.id != unpriced.currency?.id ||
            latest.lines.any((line) => !line.needsCost)) {
          return;
        }
        return selectCurrency(match.first);
      }
      if (page++ >= options.totalPages) return;
    }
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
      allowUnreferencedManual: current.missingApprovedRate,
    );
    if (current == null ||
        current.blocked ||
        current.fxLoading ||
        draft == null) {
      return null;
    }
    final access = _readAccess();
    final allowed = PurchaseInvoiceAccess.receivingWarehouseIds(access);
    if (!_canCreate(draft.branchId) ||
        !PurchaseInvoiceAccess.can(
          access,
          PurchaseInvoiceAccess.costsPermission,
        ) ||
        (draft.fxSelection?.side == FxRateSide.manual &&
            !PurchaseInvoiceAccess.can(
              access,
              PurchaseInvoiceAccess.manualFxPermission,
            )) ||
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
        if (userId != null) {
          _stash.take(
            userId,
            invoiceId: id,
            copyFrom: _copyFrom,
            proposal: _proposal,
          );
        }
        emit(current.copyWith(saving: false, dirty: false));
        return invoice.id;
      },
    );
  }

  /// Keeps the active invoice before leaving for product creation.
  bool stashForProductCreation() {
    final current = _ready;
    final userId = _readAccess()?.userId;
    if (current == null || current.blocked || userId == null) return false;
    _stash.keep(
      userId,
      current,
      savedInvoice: _savedInvoice,
      copyFrom: _copyFrom,
      proposal: _proposal,
    );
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
