part of 'print_settings_screen.dart';

Widget _pickPrinterOption<T>(
  Map<T, String> values,
  T? current,
  ValueChanged<T> change, {
  required bool busy,
}) => AppChipSelect<T>(
  multiple: false,
  selected: {?current},
  options: [
    for (final entry in values.entries)
      AppChipOption(value: entry.key, label: entry.value),
  ],
  onChanged: (value) {
    if (!busy && value.isNotEmpty) change(value.first);
  },
);

extension on _PrintSettingsScreenState {
  AppPageSection _devicesSection(
    BuildContext context,
    PrinterSettingsState state, {
    required bool busy,
  }) {
    final devices = state.devices;
    final dialog = devices?.supportsSystemDialog ?? false;
    final printers = devices?.printers ?? const <String>[];
    final ports = devices?.ports ?? const <String>[];
    final transport = service.webSerialTransport;
    final web =
        devices?.webSerialAvailable ??
        (transport is WebSerialPrintTransport && transport.isAvailable);
    final serial = method == PrinterSendMethod.serial;
    final methods = {
      if (dialog || method == PrinterSendMethod.systemDialog)
        PrinterSendMethod.systemDialog: _K.systemDialog,
      if (printers.isNotEmpty || method == PrinterSendMethod.systemPrinter)
        PrinterSendMethod.systemPrinter: _K.printer,
      if (ports.isNotEmpty || web || serial)
        PrinterSendMethod.serial: web ? _K.webSerial : _K.serialPort,
    };

    Widget pick<T>(Map<T, String> values, T? current, ValueChanged<T> change) =>
        AppChipSelect<T>(
          multiple: false,
          selected: {?current},
          options: [
            for (final entry in values.entries)
              AppChipOption(value: entry.key, label: entry.value),
          ],
          onChanged: (value) {
            if (!busy && value.isNotEmpty) change(value.first);
          },
        );

    String label(AppKey key) => key.tr(context: context);
    Map<String, String> destinations(List<String> known, String? saved) => {
      for (final value in known) value: value,
      if (saved != null && !known.contains(saved))
        saved: _K.disconnected.tr(
          context: context,
          namedArgs: {'device': saved},
        ),
    };

    return AppPageSection(
      titleKey: _K.printer,
      children: [
        pick(
          {for (final entry in methods.entries) entry.key: label(entry.value)},
          method,
          (value) => _edit(() => method = value),
        ),
        if (method == PrinterSendMethod.systemPrinter)
          pick(
            destinations(printers, printer),
            printer,
            (value) => _edit(() => printer = value),
          ),
        if (serial && !web)
          pick(
            destinations(ports, port),
            port,
            (value) => _edit(() => port = value),
          ),
        if (serial && web)
          AppButtonGroup(
            buttons: [
              AppButton(
                _K.choosePort,
                onPressed: busy ? null : () => _choosePort(state.role),
                isLoading: choosingPort,
              ),
            ],
          ),
        if (serial)
          pick(
            {
              PrinterMediaType.continuous: label(_K.continuous),
              PrinterMediaType.dieCut: label(_K.dieCut),
            },
            media,
            (value) => _edit(() => media = value),
          ),
        for (final entry in fields.entries)
          if (serial || !{_K.baud, _K.feed}.contains(entry.key))
            IgnorePointer(
              ignoring: busy,
              child: AppTextField(
                controller: entry.value,
                labelKey:
                    entry.key == _K.feed && media == PrinterMediaType.dieCut
                    ? _K.gap
                    : entry.key,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
            ),
        if (serial)
          AppSwitch(
            value: cut,
            labelKey: _K.cut,
            onChanged: busy ? null : (value) => _edit(() => cut = value),
          ),
      ],
    );
  }
}

ComposedDocument _testDocument(
  BuildContext context,
  PrinterRole role,
  PrinterRoleSettings settings,
) {
  final serial = settings.method == PrinterSendMethod.serial;
  final widthDots =
      settings.printableWidthDots ??
      PrinterRoleSettings.defaultPrintableWidthDots;
  final (width, height) = switch (role) {
    PrinterRole.label => (50.0, 30.0),
    PrinterRole.receipt => (widthDots * 25.4 / settings.dpi, 45.0),
    PrinterRole.document => (210.0, 297.0),
  };
  final template = PrintTemplate(
    id: 'test.device',
    name: _K.test.tr(context: context),
    kind: PrintTemplateKind.label,
    printerRole: role,
    widthMm: role == PrinterRole.receipt && !serial ? 80.0 : width,
    heightMm: role == PrinterRole.receipt ? null : height,
    schemaVersion: 1,
    elements: [
      PrintStaticTextElement(_K.test.tr(context: context)),
      const PrintStaticTextElement('1234567890'),
    ],
  );
  if (role != PrinterRole.label) {
    return ComposedDocument(
      useStationery: true,
      template: template,
      records: [
        ComposedRecord([
          printLine(template.name, id: 'title', bold: true, size: PrintTypeScale.title),
          printRule(), printLine('1234567890', align: PrintTextAlignment.center),
        ]),
      ],
      issues: const [],
    );
  }
  return PrintComposer.compose(
    template: template,
    records: [PrintRecord(const {})],
    registry: PrintFieldRegistry(const []),
  );
}
