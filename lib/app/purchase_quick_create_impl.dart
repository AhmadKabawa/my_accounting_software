import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/di/parties_di.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_role_editor.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/purchase_quick_create.dart';

class PurchaseQuickCreateImpl implements PurchaseQuickCreate {
  const PurchaseQuickCreateImpl();

  @override
  bool get canCreateSupplier => partiesAccess().write(PartyKind.supplier);

  @override
  Future<PurchaseSupplierOption?> supplier(BuildContext context) async {
    if (!canCreateSupplier) return null;
    final cubit = sl<PartyDetailCubit>(param1: PartyKind.supplier, param2: null)
      ..load();
    try {
      final saved = await showAppFormDialog<PartyRole>(
        context,
        (_) => PartyRoleEditor(cubit: cubit),
      );
      if (saved == null) return null;
      return PurchaseSupplierOption(
        id: saved.id,
        partyId: saved.partyId,
        name: saved.draft.company ?? saved.party?.draft.name ?? '${saved.id}',
        defaultCurrencyId: saved.draft.defaultCurrencyId,
        paymentTermsDays: saved.draft.terms,
      );
    } finally {
      await cubit.close();
    }
  }
}
