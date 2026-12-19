import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import 'package:accounting_software/app/features/print_templates/presentation/cubit/printer_settings_cubit.dart';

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
  PrinterSendMethod method = PrinterSendMethod.systemDialog;
  bool cut = false;
  String? printer;
  String? port;
  AppKey? message;

  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _populate(PrinterRoleSettings settings) {
    method = settings.method;
    cut = settings.cutAfterPrint;
    printer = settings.systemPrinterName;
    port = settings.portName;
    fields[_K.dpi]!.text = settings.dpi.toString();
    fields[_K.baud]!.text = settings.baudRate.toString();
    fields[_K.dots]!.text =
        (settings.printableWidthDots ??
                PrinterRoleSettings.defaultPrintableWidthDots)
            .toString();
    fields[_K.offsetX]!.text = settings.calibrationOffsetXMm.toString();
    fields[_K.offsetY]!.text = settings.calibrationOffsetYMm.toString();
  }

  PrinterRoleSettings? _formSettings() =>
      PrinterRoleSettings.fromJson({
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

  Future<void> _save(
    BuildContext context,
    PrinterSettingsState state, {
    bool test = false,
  }) async {
    final cubit = context.read<PrinterSettingsCubit>();
    final settings = _formSettings();
    if (settings == null || cubit.validate(settings) != null) {
      setState(() => message = _K.invalid);
      return;
    }
    if (!test) {
      final saved = await cubit.save(settings);
      if (saved && mounted) setState(() => message = _K.configured);
      return;
    }

    final template = PrintTemplate(
      id: 'test.device',
      name: _K.test.tr(context: context),
      kind: PrintTemplateKind.label,
      printerRole: state.role,
      widthMm: 50,
      heightMm: 30,
      schemaVersion: 1,
      elements: [
        PrintStaticTextElement(_K.test.tr(context: context)),
        const PrintStaticTextElement('1234567890'),
      ],
    );
    final document = PrintComposer.compose(
      template: template,
      records: [PrintRecord(const {})],
      registry: PrintFieldRegistry(const []),
    );
    final outcome = await service.print(document, settingsOverride: settings);
    if (mounted) setState(() => message = printOutcomeMessage(outcome));
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<
    PrinterSettingsCubit,
    PrinterSettingsState
  >(
    listener: (context, state) {
      if (state.status == PrinterSettingsLoadStatus.ready &&
          state.settings != null) {
        setState(() {
          _populate(state.settings!);
          message = null;
        });
      } else if (state.failure != null) {
        setState(() => message = _K.failed);
      } else if (state.actionFailure != null) {
        setState(() {
          message = state.actionFailure == PrinterSettingsFailure.invalidSettings
              ? _K.invalid
              : _K.failed;
        });
      } else if (state.action == PrinterSettingsAction.reset) {
        setState(() => message = null);
      }
    },
    builder: (context, state) {
      final devices = state.devices;
      final busy = state.status == PrinterSettingsLoadStatus.loading ||
          state.saving;
      final dialog = devices?.supportsSystemDialog ?? false;
      final printers = devices?.printers ?? const <String>[];
      final ports = devices?.ports ?? const <String>[];
      final web = devices?.webSerialAvailable ?? false;
      final methods = {
        if (dialog) PrinterSendMethod.systemDialog: _K.systemDialog,
        if (printers.isNotEmpty) PrinterSendMethod.systemPrinter: _K.printer,
        if (ports.isNotEmpty || web)
          PrinterSendMethod.serial: web ? _K.webSerial : _K.serialPort,
      };

      Widget pick<T>(
        Map<T, String> values,
        T? current,
        ValueChanged<T> change,
      ) => AppChipSelect<T>(
        multiple: false,
        selected: {?current},
        options: [
          for (final entry in values.entries)
            AppChipOption(value: entry.key, label: entry.value),
        ],
        onChanged: (value) {
          if (value.isNotEmpty) change(value.first);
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
                  if (state.status == PrinterSettingsLoadStatus.failed) ...[
                    const AppText(_K.failed),
                    AppButton(
                      _K.reload,
                      onPressed: () =>
                          context.read<PrinterSettingsCubit>().load(),
                    ),
                  ],
                  pick(
                    {
                      PrinterRole.label: _K.label.tr(context: context),
                      PrinterRole.receipt: _K.receipt.tr(context: context),
                      PrinterRole.document: _K.document.tr(context: context),
                    },
                    state.role,
                    (value) => context.read<PrinterSettingsCubit>().selectRole(value),
                  ),
                  if (!busy && !methods.containsKey(method))
                    const AppText(_K.unsupported),
                  if (dialog && methods.length == 1) const AppText(_K.dialogOnly),
                  pick(
                    {
                      for (final entry in methods.entries)
                        entry.key: entry.value.tr(context: context),
                    },
                    method,
                    (value) => setState(() {
                      method = value;
                      message = null;
                    }),
                  ),
                  if (method == PrinterSendMethod.systemPrinter)
                    pick(
                      {for (final value in printers) value: value},
                      printer,
                      (value) => setState(() => printer = value),
                    ),
                  if (method == PrinterSendMethod.serial && !web)
                    pick(
                      {for (final value in ports) value: value},
                      port,
                      (value) => setState(() => port = value),
                    ),
                  for (final entry in fields.entries)
                    if (entry.key != _K.baud ||
                        method == PrinterSendMethod.serial)
                      AppTextField(
                        controller: entry.value,
                        labelKey: entry.key,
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
                      onChanged: (value) =>
                          setState(() => cut = value.isNotEmpty),
                    ),
                  if (message case final current?) AppText(current),
                  Wrap(
                    spacing: context.ui.spacing.sm,
                    children: [
                      AppButton(
                        _K.apply,
                        onPressed: () => _save(context, state),
                      ),
                      AppButton(
                        _K.test,
                        onPressed: () => _save(context, state, test: true),
                      ),
                      AppButton(
                        _K.reset,
                        onPressed: () async {
                          final reset = await context
                              .read<PrinterSettingsCubit>()
                              .reset();
                          if (reset && mounted) {
                            setState(() => message = null);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
