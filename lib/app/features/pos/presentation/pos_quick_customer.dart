part of 'pos_customer.dart';

typedef _QuickCustomer = ({String name, String phone});

Future<PosJson?> _quick(BuildContext context, PosController c) async {
  final value = await showAppFormDialog<_QuickCustomer>(
    context, (_) => const _QuickCustomerDialog(),
  );
  if (value == null) return null;
  return c.repo.rpc('quick_add_customer', {
    'p_name': value.name,
    'p_phone': posNumber(value.phone),
  });
}

class _QuickCustomerDialog extends StatefulWidget {
  const _QuickCustomerDialog();

  @override
  State<_QuickCustomerDialog> createState() => _QuickCustomerDialogState();
}

class _QuickCustomerDialogState extends State<_QuickCustomerDialog> {
  final name = TextEditingController();
  final phone = TextEditingController();

  bool get valid => name.text.trim().isNotEmpty && phone.text.trim().isNotEmpty;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: PosKeys.quickCustomer,
    saveLabelKey: PosKeys.confirm,
    cancelLabelKey: PosKeys.cancel,
    requireDirtyToSave: false,
    saveEnabled: valid,
    onSave: () async {
      if (valid) {
        Navigator.of(context).pop((name: name.text.trim(), phone: phone.text.trim()));
      }
    },
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppTextField(
          controller: name,
          labelKey: PosKeys.customerName,
          isRequired: true,
          onChanged: (_) => setState(() {}),
        ),
        AppTextField(
          controller: phone,
          labelKey: PosKeys.phone,
          keyboardType: TextInputType.phone,
          isRequired: true,
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
  );
}
