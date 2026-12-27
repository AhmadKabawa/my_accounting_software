part of 'pos_customer.dart';

Future<PosJson?> _quick(BuildContext context, PosController c) async {
  final value = await PartiesRoutes.quickCreateCustomer(
    context,
    canQuickAdd: () => c.can('parties.quick_add'),
    title: PosKeys.quickCustomer,
    nameLabel: PosKeys.customerName,
    phoneLabel: PosKeys.phone,
    cancel: PosKeys.cancel,
    confirm: PosKeys.confirm,
  );
  if (value == null || !c.can('parties.quick_add')) return null;
  return c.repo.rpc('quick_add_customer', {
    'p_name': value.name,
    'p_phone': posNumber(value.phone),
  });
}
