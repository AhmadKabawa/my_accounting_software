import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';

class PartyAccess {
  const PartyAccess({required this.ready, required this.can, this.scopeKey});
  final bool Function() ready;
  final bool Function(Permission) can;
  /// Immutable authenticated scope; absent keys must never permit count reuse.
  final Object? Function()? scopeKey;

  static final readPermission = Permissions.parties.view;
  bool get partiesRead => ready() && can(readPermission);
  bool get manage => partiesRead && can(Permissions.parties.manage);
  bool read(PartyKind kind) =>
      partiesRead &&
      (can(Permissions.parties.view) ||
          can(Permissions.accounting.view) ||
          (kind == PartyKind.supplier
              ? can(Permissions.purchasing.view)
              : can(Permissions.sales.view) || can(Permissions.sales.create)));
  bool write(PartyKind kind) =>
      read(kind) &&
      (manage ||
          kind == PartyKind.supplier && can(Permissions.purchasing.create));
  bool get notesRead =>
      ready() &&
      (can(Permissions.parties.view) || can(Permissions.purchasing.view));
  bool get notesWrite =>
      notesRead && (manage || can(Permissions.purchasing.create));
  bool get balancesRead =>
      ready() &&
      (can(Permissions.parties.view) ||
          can(Permissions.accounting.view) ||
          can(Permissions.finance.view) ||
          can(Permissions.reports.view));
  bool get invoicesRead =>
      ready() &&
      (can(Permissions.purchasing.view) ||
          can(Permissions.purchasing.create) ||
          can(Permissions.purchasing.post) ||
          can(Permissions.accounting.view) ||
          can(Permissions.reports.view) ||
          can(Permissions.finance.view));
}
