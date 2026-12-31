part of 'print_settings_screen.dart';

final class _StationeryForm {
  final layout = TextEditingController();
  final phone = TextEditingController();
  final logo = TextEditingController();
  bool showCustomer = true;
  bool showPhone = true, showLogo = true, showOperator = true, showBarcode = true;

  void dispose() {
    layout.dispose();
    phone.dispose();
    logo.dispose();
  }

  void load(PrintStationery value) {
    layout.text = value.layout;
    phone.text = value.phone;
    logo.text = value.logo;
    showCustomer = value.showCustomer;
    showPhone = value.showPhone;
    showLogo = value.showLogo;
    showOperator = value.showOperator;
    showBarcode = value.showBarcode;
  }

  Map<String, Object> values() => {
    'layout': layout.text, 'phone': phone.text, 'logo': logo.text,
    'showCustomer': showCustomer,
    'showLogo': showLogo, 'showPhone': showPhone,
    'showOperator': showOperator, 'showBarcode': showBarcode,
  };
}

extension on _PrintSettingsScreenState {
  AppPageSection _stationerySection(PrinterRole role, bool busy) {
    final form = stationery;
    return AppPageSection(
      titleKey: _K.stationery,
      children: [
        const AppText(_K.stationeryHint),
        for (final (label, controller) in [
          (_K.stationeryPhone, form.phone),
          (_K.stationeryLogo, form.logo),
          (_K.stationeryLayout, form.layout),
        ])
          IgnorePointer(
            ignoring: busy,
            child: AppTextField(controller: controller, labelKey: label),
          ),
        AppSwitch(labelKey: _K.showPhone, value: form.showPhone,
          onChanged: busy ? null : (v) => _edit(() => form.showPhone = v)),
        AppSwitch(labelKey: _K.showLogo, value: form.showLogo,
          onChanged: busy ? null : (v) => _edit(() => form.showLogo = v)),
        if (role == PrinterRole.receipt) ...[
          AppSwitch(labelKey: _K.showCustomer, value: form.showCustomer,
            onChanged: busy ? null : (v) => _edit(() => form.showCustomer = v)),
          AppSwitch(labelKey: _K.showOperator, value: form.showOperator,
            onChanged: busy ? null : (v) => _edit(() => form.showOperator = v)),
          AppSwitch(labelKey: _K.showInvoiceBarcode, value: form.showBarcode,
            onChanged: busy ? null : (v) => _edit(() => form.showBarcode = v)),
        ],
      ],
    );
  }
}
