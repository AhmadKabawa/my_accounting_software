import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_access.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_lookup_field.dart';
import '../party_access.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import '../widgets/party_create_dialog.dart';

abstract final class PartiesRoutes {
  /// Shared quick-create surface exposed through the feature routing boundary.
  static Future<({String name, String phone})?> quickCreateCustomer(
    BuildContext context, {
    required bool Function() canQuickAdd,
    required AppKey title,
    required AppKey nameLabel,
    required AppKey phoneLabel,
    required AppKey cancel,
    required AppKey confirm,
  }) => PartyCreateDialog.quick(
    context,
    canQuickAdd: canQuickAdd,
    title: title,
    nameLabel: nameLabel,
    phoneLabel: phoneLabel,
    cancel: cancel,
    confirm: confirm,
  );

  static const overview = RouteItem('/parties', 'parties.overview');
  static const suppliers = RouteItem('/parties/suppliers', 'parties.suppliers');
  static const newSupplier = RouteItem(
    '/parties/suppliers/new',
    'parties.newSupplier',
  );
  static const supplierDetails = RouteItem(
    '/parties/suppliers/:id',
    'parties.supplierDetails',
  );
  static bool canReadSupplier(AccessSnapshot access) => access.permissions.any(
    (permission) => permission.covers(PartyAccess.readPermission),
  );

  static const customers = RouteItem('/parties/customers', 'parties.customers');
  static const newCustomer = RouteItem(
    '/parties/customers/new',
    'parties.newCustomer',
  );
  static const customerDetails = RouteItem(
    '/parties/customers/:id',
    'parties.customerDetails',
  );

  static final ownerReadPermission = OwnerAccess.read;
  static const ownerLabel = OwnerKeys.title;
  static const ownerDescription = OwnerKeys.description;
  static bool canReadOwners(AccessCubit access) => OwnerAccess.canRead(access);
  static Widget relatedPartyPicker({
    required ({int id, String label})? selected,
    required bool enabled,
    required ValueChanged<({int id, String label})?> onChanged,
  }) => PartyLookupField(
    label: PartyKeys.chooseParty, enabled: enabled,
    selected: selected == null ? null : PartyReference(id: selected.id, label: selected.label),
    onChanged: (value) => onChanged(value == null ? null : (id: value.id, label: value.label)),
  );

  static const owners = RouteItem('/parties/owners', 'parties.owners');
  static const ownerDetails = RouteItem('/parties/owners/:id', 'parties.ownerDetails');
  static const all = <RouteItem>[overview, suppliers, customers, owners];
  static const forms = <RouteItem>[
    ownerDetails,
    newSupplier,
    supplierDetails,
    newCustomer,
    customerDetails,
  ];
}
