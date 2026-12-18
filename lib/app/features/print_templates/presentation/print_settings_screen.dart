import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';

typedef _K = PrintTemplateKeys;

class PrintSettingsScreen extends StatefulWidget {
  const PrintSettingsScreen({super.key});
  @override
  State<PrintSettingsScreen> createState() => _PrintSettingsScreenState();
}

class _PrintSettingsScreenState extends State<PrintSettingsScreen> {
  final service = sl<PrintDocumentService>();
  final fields = {
    for (final key in [_K.baud, _K.dpi, _K.dots, _K.offsetX, _K.offsetY])
      key: TextEditingController(),
  };
  PrinterRole role = PrinterRole.label;
  PrinterSendMethod method = PrinterSendMethod.systemDialog;
  bool busy = true, cut = false;
  String? printer, port;
  List<String> printers = const [], ports = const [];
  bool dialog = false, web = false;
  AppKey? message;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    await _run(() async {
      final system = service.systemTransport;
      final serial = service.serialTransport;
      if (serial is SerialPrintTransport && serial.isPlatformSupported) {
        ports = await serial.listPorts();
      }
      web =
          !serial.isPlatformSupported &&
          (service.webSerialTransport?.isAvailable ?? false);
      await _read();
      dialog = await system.supportsSystemDialog;
      if (await system.supportsDirectPrint) {
        printers = await system.listPrinters();
      }
    });
  }

  Future<void> _read() async {
    final saved = await service.settingsForRole(role);
    if (!mounted) return;
    method = saved.method;
    cut = saved.cutAfterPrint;
    printer = saved.systemPrinterName;
    port = saved.portName;
    fields[_K.dpi]!.text = saved.dpi.toString();
    fields[_K.baud]!.text = saved.baudRate.toString();
    fields[_K.dots]!.text =
        (saved.printableWidthDots ??
                PrinterRoleSettings.defaultPrintableWidthDots)
            .toString();
    fields[_K.offsetX]!.text = saved.calibrationOffsetXMm.toString();
    fields[_K.offsetY]!.text = saved.calibrationOffsetYMm.toString();
  }

  Future<void> _run(Future<void> Function() task) async {
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await task();
    } catch (_) {
      message = _K.failed;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _save({bool test = false}) => _run(() async {
    final settings = PrinterRoleSettings.fromJson({
      'method': method.name,
      'portName': method == PrinterSendMethod.serial ? port : null,
      'systemPrinterName': method == PrinterSendMethod.systemPrinter
          ? printer
          : null,
      'baudRate': int.tryParse(fields[_K.baud]!.text),
      'dpi': int.tryParse(fields[_K.dpi]!.text),
      'printableWidthDots': int.tryParse(fields[_K.dots]!.text),
      'cutAfterPrint': cut,
      'calibrationOffsetXMm': double.tryParse(fields[_K.offsetX]!.text),
      'calibrationOffsetYMm': double.tryParse(fields[_K.offsetY]!.text),
    });
    if (settings == null ||
        settings.printableWidthDots == null ||
        settings.dpi > 600 ||
        settings.printableWidthDots! > 4096 ||
        (method == PrinterSendMethod.systemPrinter &&
            !printers.contains(printer)) ||
        (method == PrinterSendMethod.systemDialog && !dialog) ||
        (method == PrinterSendMethod.serial && !web && !ports.contains(port))) {
      message = _K.invalid;
      return;
    }
    if (!test) {
      await service.settingsStore.write(role, settings);
      message = _K.configured;
      return;
    }
    if (!mounted) return;
    final template = PrintTemplate(
      id: 'test.device',
      name: _K.test.tr(context: context),
      kind: PrintTemplateKind.label,
      printerRole: role,
      widthMm: 50,
      heightMm: 30,
      schemaVersion: 1,
      elements: [
        PrintStaticTextElement(_K.test.tr(context: context)),
        const PrintStaticTextElement('1234567890'),
      ],
    );
    final doc = PrintComposer.compose(
      template: template,
      records: [PrintRecord(const {})],
      registry: PrintFieldRegistry(const []),
    );
    message = printOutcomeMessage(
      await service.print(doc, settingsOverride: settings),
    );
  });

  @override
  Widget build(BuildContext context) {
    final methods = {
      if (dialog) PrinterSendMethod.systemDialog: _K.systemDialog,
      if (printers.isNotEmpty) PrinterSendMethod.systemPrinter: _K.printer,
      if (ports.isNotEmpty || web)
        PrinterSendMethod.serial: web ? _K.webSerial : _K.serialPort,
    };
    Widget pick<T>(Map<T, String> values, T? current, ValueChanged<T> change) =>
        AppChipSelect<T>(
          multiple: false,
          selected: {?current},
          options: [
            for (final e in values.entries)
              AppChipOption(value: e.key, label: e.value),
          ],
          onChanged: (v) {
            if (v.isNotEmpty) change(v.first);
          },
        );
    return Scaffold(
      body: SafeArea(
        child: FormPageTemplate(
          titleKey: _K.settings,
          child: AbsorbPointer(
            absorbing: busy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.md,
              children: [
                AppButton(
                  _K.close,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                pick(
                  {
                    PrinterRole.label: _K.label.tr(context: context),
                    PrinterRole.receipt: _K.receipt.tr(context: context),
                    PrinterRole.document: _K.document.tr(context: context),
                  },
                  role,
                  (v) => _run(() async {
                    role = v;
                    await _read();
                  }),
                ),
                if (!busy && !methods.containsKey(method))
                  const AppText(_K.unsupported),
                if (dialog && methods.length == 1) const AppText(_K.dialogOnly),
                pick(
                  {
                    for (final e in methods.entries)
                      e.key: e.value.tr(context: context),
                  },
                  method,
                  (v) => setState(() => method = v),
                ),
                if (method == PrinterSendMethod.systemPrinter)
                  pick(
                    {for (final p in printers) p: p},
                    printer,
                    (v) => setState(() => printer = v),
                  ),
                if (method == PrinterSendMethod.serial && !web)
                  pick(
                    {for (final p in ports) p: p},
                    port,
                    (v) => setState(() => port = v),
                  ),
                for (final e in fields.entries)
                  if (e.key != _K.baud || method == PrinterSendMethod.serial)
                    AppTextField(
                      controller: e.value,
                      labelKey: e.key,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                if (method == PrinterSendMethod.serial)
                  AppChipSelect<bool>(
                    options: [
                      AppChipOption(
                        value: true,
                        label: _K.cut.tr(context: context),
                      ),
                    ],
                    selected: {if (cut) true},
                    onChanged: (v) => setState(() => cut = v.isNotEmpty),
                  ),
                if (message case final m?) AppText(m),
                Wrap(
                  spacing: context.ui.spacing.sm,
                  children: [
                    AppButton(_K.apply, onPressed: () => _save()),
                    AppButton(_K.test, onPressed: () => _save(test: true)),
                    AppButton(
                      _K.reset,
                      onPressed: () => _run(() async {
                        await service.settingsStore.delete(role);
                        await _read();
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
