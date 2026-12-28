import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import '../domain/pos_collection_flow.dart';
import '../domain/pos_collection_models.dart';
import '../domain/pos_keys.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import '../domain/pos_models.dart' show posUuid;
import 'localization/pos_collection_keys.dart';

part 'pos_collection_fields.part.dart';
part 'pos_collection_receipt.part.dart';

typedef _K = PosCollectionKeys;

Future<void> showPosCollection(
  BuildContext context, {
  required PosCollectionGateway gateway,
  required StorageService storage,
  required AccessCubit access,
  required Future<PrintDocumentOutcome> Function(ComposedDocument) sendPrint,
  required int? session,
}) async {
  final actor = access.state.snapshot?.userId;
  final branch = access.state.selectedBranchId;
  if (actor == null || branch == null) return;
  await showTransactionDialog<bool>(context, (_) => _CollectionDialog(
    gateway: gateway, storage: storage, access: access, sendPrint: sendPrint,
    actor: actor, branch: branch, session: session,
  ));
}

class _CollectionDialog extends StatefulWidget {
  const _CollectionDialog({
    required this.gateway, required this.storage, required this.access,
    required this.sendPrint, required this.actor, required this.branch,
    required this.session,
  });
  final PosCollectionGateway gateway;
  final StorageService storage;
  final AccessCubit access;
  final Future<PrintDocumentOutcome> Function(ComposedDocument) sendPrint;
  final String actor;
  final int branch;
  final int? session;

  @override
  State<_CollectionDialog> createState() => _CollectionState();
}

class _CollectionState extends State<_CollectionDialog> {
  late final flow = PosCollectionFlow(
    gateway: widget.gateway, storage: widget.storage,
    actor: widget.actor, branch: widget.branch, canUse: _allowed,
  );
  final amount = TextEditingController();
  List<CollectionChoice> customers = [];
  CollectionContext? debt;
  int? customer, currency, account;
  String search = '';
  int searchRevision = 0, contextRevision = 0;
  bool ready = false, busy = false, searchBusy = false, more = false;
  bool searchFailed = false, contextBusy = false, contextFailed = false;
  bool error = false, printFailed = false;

  bool _allowed() => mounted && widget.access.state.isReady &&
      widget.access.state.snapshot?.userId == widget.actor &&
      widget.access.state.selectedBranchId == widget.branch &&
      widget.access.canOperate(const Permission('pos.session')) &&
      widget.access.canOperate(const Permission('finance.payments'));

  // Part extensions delegate state changes to the owning State object.
  void _updateUi(VoidCallback update) {
    if (mounted) setState(update);
  }

  CollectionCurrency? get selected =>
      debt?.currencies.where((value) => value.id == currency).firstOrNull;
  Money? get entered {
    final current = selected;
    if (current == null || account == null) return null;
    try {
      final input = ScanInputNormalizer.normalize(amount.text).replaceAll('٫', '.');
      if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(input)) return null;
      final value = Money.parse(input, current.id);
      if (value.isPositive && value <= current.debt &&
          current.accounts.any((a) => a.id == account)) return value;
    } catch (_) {
      // Invalid input is a disabled submit, never a rounded float.
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _restore();
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    if (busy) return;
    setState(() { busy = true; error = false; });
    try {
      await flow.restore();
      if (mounted) setState(() => ready = true);
    } catch (_) {
      if (mounted) setState(() {
        ready = flow.pending != null;
        error = true;
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted && ready && flow.pending == null && widget.session != null) {
      await _search('');
    }
  }

  Future<void> _search(String query, {bool append = false}) async {
    if (!_allowed() || widget.session == null || flow.pending != null) return;
    final revision = ++searchRevision;
    final offset = append ? customers.length : 0;
    setState(() {
      search = query;
      searchBusy = true;
      searchFailed = false;
      if (!append) { customers = []; more = false; }
    });
    try {
      final page = await widget.gateway.collectionCustomers(widget.session!, query, offset);
      if (page.branchId != widget.branch || page.sessionId != widget.session) {
        throw StateError('Unexpected customer scope');
      }
      if (mounted && _allowed() && revision == searchRevision) {
        setState(() {
          customers = append ? [...customers, ...page.rows] : page.rows;
          more = page.hasMore;
        });
      }
    } catch (_) {
      if (mounted && revision == searchRevision) setState(() => searchFailed = true);
    } finally {
      if (mounted && revision == searchRevision) setState(() => searchBusy = false);
    }
  }

  Future<void> _choose(int? id) async {
    final revision = ++contextRevision;
    setState(() {
      customer = id;
      debt = null;
      currency = null;
      account = null;
      amount.clear();
      contextBusy = id != null;
      contextFailed = false;
    });
    if (id == null || !_allowed() || widget.session == null) return;
    try {
      final result = await widget.gateway.collectionContext(widget.session!, id);
      if (result.branchId != widget.branch || result.sessionId != widget.session ||
          result.customer.id != id) throw StateError('Unexpected debt scope');
      if (mounted && _allowed() && revision == contextRevision) {
        setState(() {
          debt = result;
          if (result.currencies.length == 1) _selectCurrency(result.currencies.single.id);
        });
      }
    } catch (_) {
      if (mounted && revision == contextRevision) setState(() => contextFailed = true);
    } finally {
      if (mounted && revision == contextRevision) setState(() => contextBusy = false);
    }
  }

  void _selectCurrency(int? id) {
    currency = id;
    account = null;
    amount.clear();
    final options = selected?.accounts;
    if (options?.length == 1) account = options!.single.id;
  }

  Future<void> _operation(Future<void> Function() task) async {
    if (busy || !_allowed()) return;
    setState(() { busy = true; error = false; });
    try {
      await task();
    } catch (_) {
      if (mounted) setState(() => error = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<EntityEditorOutcome?> _submit() async {
    if (!_allowed() || busy) return null;
    if (flow.reply?.terminal == true) {
      await _operation(flow.acknowledge);
      return !error && flow.pending == null ? const EntityEditorSuccess(true) : null;
    }
    if (flow.pending != null) {
      await _operation(flow.check);
      return null;
    }
    final value = entered;
    if (widget.session == null || customer == null || account == null || value == null) return null;
    final request = CollectionRequest(id: posUuid(), session: widget.session!,
      customer: customer!, account: account!, amount: value);
    final confirmed = await showConfirmDialog(context, titleKey: _K.post,
      messageKey: _K.confirm, severity: ConfirmDialogSeverity.warning);
    if (!confirmed || !_allowed()) return null;
    await _operation(() => flow.start(request));
    return null;
  }

  Future<EntityEditorOutcome?> _cancelRequest() async {
    final confirmed = await showConfirmDialog(context, titleKey: _K.cancelRequest,
      messageKey: _K.confirmCancel, severity: ConfirmDialogSeverity.warning);
    if (confirmed && _allowed()) await _operation(flow.cancel);
    return null;
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.access,
    builder: (context, _) {
      final allowed = _allowed();
      final pending = flow.pending != null;
      final terminal = flow.reply?.terminal == true;
      return EntityEditor(config: EntityEditorConfig(
        titleKey: _K.title,
        state: !allowed || (!ready && error) ? AppPageState.error :
            !ready ? AppPageState.loading : AppPageState.content,
        loadError: _K.scopeError,
        onRetry: allowed ? _restore : null,
        saving: busy,
        isDirty: () => !pending && entered != null,
        canSave: allowed && ready && !busy && (pending || entered != null),
        saveLabelKey: terminal ? _K.acknowledge : pending ? _K.check : _K.post,
        onSave: _submit,
        secondaryAction: pending && !terminal
            ? EntityEditorSecondaryAction(labelKey: _K.cancelRequest,
                enabled: !busy && allowed, submit: _cancelRequest)
            : null,
        footerSummary: allowed && !pending && selected != null ? _debtSummary() : null,
        builder: (_, _) => FormSection(children: [
          if (error) const InlineBanner(messageKey: _K.scopeError, variant: InlineBannerVariant.error),
          if (pending) _recoveryBody()
          else if (widget.session == null) const AppText(_K.openShift)
          else _fields(),
        ]),
      ));
    },
  );
}
