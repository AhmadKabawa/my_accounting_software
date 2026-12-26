part of 'pos_customer.dart';

typedef _QuickCustomer = ({String name, String phone});

Future<PosJson?> _quick(BuildContext context, PosController c) async {
  final value = await showTransactionDialog<_QuickCustomer>(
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
  Widget build(BuildContext context) => AppCard(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(PosKeys.quickCustomer, type: AppTextType.titleLarge),
        context.ui.spacing.gap(AppSpacing.sm),
        AppTextField(
          controller: name,
          labelKey: PosKeys.customerName,
          isRequired: true,
          onChanged: (_) => setState(() {}),
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        AppTextField(
          controller: phone,
          labelKey: PosKeys.phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          isRequired: true,
          onChanged: (_) => setState(() {}),
          onSubmitted: _finish,
        ),
        context.ui.spacing.gap(AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          children: [
            AppButton(
              PosKeys.cancel,
              onPressed: () => Navigator.of(context).pop(),
              variant: AppButtonVariant.outlined,
              size: AppButtonSize.large,
            ),
            AppButton(
              PosKeys.confirm,
              onPressed: valid ? _finish : null,
              size: AppButtonSize.large,
            ),
          ],
        ),
      ],
    ),
  );

  void _finish() {
    if (valid) {
      Navigator.of(context).pop((
        name: name.text.trim(),
        phone: phone.text.trim(),
      ));
    }
  }
}
