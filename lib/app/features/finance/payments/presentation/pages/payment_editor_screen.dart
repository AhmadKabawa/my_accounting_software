import 'package:accounting_software/app/features/finance/financial_accounts/presentation/routing/financial_accounts_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_lookups.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart';
import 'payment_transaction_dialog.dart';
import 'payment_voucher_detail.dart';

typedef _K = PaymentVoucherKeys;

class PaymentEditorScreen extends StatelessWidget {
  const PaymentEditorScreen({
    super.key,
    required this.repository,
    required this.createLookups,
    this.id,
    this.params = const {},
  });
  final PaymentVouchersRepository repository;
  final PaymentLookups Function() createLookups;
  final int? id;
  final Map<String, String> params;
  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final branches =
        access.state.snapshot?.viewableBranches
            .where((b) => b.canOperate)
            .toList() ??
        [];
    if (!access.state.isReady ||
        !access.can(Permissions.finance.payments) ||
        branches.isEmpty)
      return const DetailPageTemplate(
        titleKey: _K.voucher,
        sections: [],
        state: AppPageState.error,
        errorKey: ErrorKeys.permission,
      );
    int? param(String name) => int.tryParse(params[name] ?? '');
    final branch = param('branch') ?? access.state.selectedBranchId;
    branches.sort((a, b) => a.id.compareTo(b.id));
    if (param('branch') != null && !branches.any((b) => b.id == branch))
      return const DetailPageTemplate(
        titleKey: _K.voucher,
        sections: [],
        state: AppPageState.error,
        errorKey: ErrorKeys.permission,
      );
    return BlocProvider(
      key: ValueKey((id, access.state.snapshot, params.toString())),
      create: (_) => PaymentEditorCubit(
        repository,
        createLookups(),
        branches.where((b) => b.id == branch).firstOrNull?.id ??
            branches.first.id,
        id: id,
        type:
            PaymentVoucherType.values
                .where((t) => t.genericEditable && t.name == params['type'])
                .firstOrNull ??
            PaymentVoucherType.supplierPayment,
        supplier: param('supplier'),
        openingParty: param('party'),
        userId: access.state.snapshot?.userId,
        invoice: param('invoice'),
      )..load(),
      child: _PaymentRoute(access: access),
    );
  }
}

class _PaymentRoute extends StatefulWidget {
  const _PaymentRoute({required this.access});
  final AccessCubit access;

  @override
  State<_PaymentRoute> createState() => _PaymentRouteState();
}

class _PaymentRouteState extends State<_PaymentRoute> {
  bool _opening = false;

  void _leave() {
    final router = GoRouter.maybeOf(context);
    if (router == null) {
      Navigator.of(context).maybePop();
    } else if (router.canPop()) {
      router.pop();
    } else {
      router.go('/finance/payments');
    }
  }

  void _open(PaymentEditorCubit editor) {
    if (_opening) return;
    _opening = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !editor.canOperate(widget.access)) return;
      final saved = await showPaymentTransaction(
        context,
        editor,
        widget.access,
      );
      if (!mounted) return;
      if (saved == true && editor.notice != null) {
        MessageViewWidgets.showMessage(
          context,
          messageKey: editor.notice!,
          type: MessageType.success,
        );
      }
      if (saved == true && !editor.editable) {
        final router = GoRouter.maybeOf(context);
        if (router != null && editor.id != null) {
          router.pushReplacement('/finance/payments/${editor.id}');
          return;
        }
      }
      _leave();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.read<PaymentEditorCubit>();
    final breadcrumb = AppBreadcrumb(
      items: [
        AppBreadcrumbItem(label: _K.title, onTap: _leave),
        AppBreadcrumbItem(label: c.id == null ? _K.add : _K.voucher),
      ],
    );
    return BlocBuilder<PaymentEditorCubit, PaymentEditorState>(
      builder: (context, state) {
        final authorized =
            state is PaymentEditorLoading ||
            !c.ready ||
            c.canOperate(widget.access);
        if (authorized && state is PaymentEditorEditing) _open(c);
        if (authorized && state is PaymentEditorReadOnly && !_opening) {
          return PaymentVoucherDetail(
            editor: c,
            canReverse: !c.type.isOwner && widget.access.can(Permissions.payment.cancel),
            canReadFinancialAccounts: FinancialAccountsRoutes.canRead(
              widget.access,
            ),
            breadcrumb: breadcrumb,
          );
        }
        return DetailPageTemplate(
          titleKey: _K.voucher,
          sections: const [],
          breadcrumb: breadcrumb,
          state: _opening
              ? AppPageState.content
              : !authorized || state is PaymentEditorUnavailable
              ? AppPageState.error
              : AppPageState.loading,
          errorKey: authorized ? state.data?.error : ErrorKeys.permission,
          onRetry: authorized ? c.load : null,
        );
      },
    );
  }
}
