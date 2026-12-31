import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'routing/print_templates_routes.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/printer_settings_cubit.dart';

part 'print_settings_devices.part.dart';
part 'print_stationery_settings.part.dart';

typedef _K = PrintTemplateKeys;

class PrintSettingsScreen extends StatefulWidget {
  const PrintSettingsScreen({super.key});

  @override
  State<PrintSettingsScreen> createState() => _PrintSettingsScreenState();
}

class _PrintSettingsScreenState extends State<PrintSettingsScreen> {
  final service = sl<PrintDocumentService>();
  final stationery = _StationeryForm();
  final fields = {
    for (final key in [
      _K.baud,
      _K.dpi,
      _K.dots,
      _K.offsetX,
      _K.offsetY,
      _K.feed,
    ])
      key: TextEditingController(),
  };
  PrinterSendMethod method = PrinterSendMethod.systemDialog;
  PrinterMediaType media = PrinterMediaType.continuous;
  int? vendorId;
  int? productId;
  bool cut = false;
  bool testing = false;
  bool choosingPort = false;
  PrintLayoutIssue? widthIssue;
  String? printer;
  String? port;
  AppKey? message;

  @override
  void dispose() {
    stationery.dispose();
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _edit(VoidCallback change) => setState(change);

  void _populate(PrinterRoleSettings settings) {
    stationery.load(settings.stationery);
    method = settings.method;
    cut = settings.cutAfterPrint;
    media = settings.mediaType;
    vendorId = settings.usbVendorId;
    productId = settings.usbProductId;
    fields[_K.feed]!.text = settings.feedMm.toString();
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

  PrinterRoleSettings? _formSettings() => PrinterRoleSettings.fromJson({
    'method': method.name,
    'stationery': stationery.values(),
    'portName': method == PrinterSendMethod.serial ? port : null,
    'systemPrinterName': method == PrinterSendMethod.systemPrinter
        ? printer
        : null,
    'baudRate': int.tryParse(fields[_K.baud]!.text),
    'dpi': int.tryParse(fields[_K.dpi]!.text),
    'printableWidthDots': int.tryParse(fields[_K.dots]!.text),
    'cutAfterPrint': cut,
    'mediaType': media.name,
    'feedMm': double.tryParse(fields[_K.feed]!.text),
    'usbVendorId': vendorId,
    'usbProductId': productId,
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
      setState(() {
        widthIssue = null;
        message = _K.invalid;
      });
      return;
    }
    if (!test) {
      await cubit.save(settings);
      return;
    }

    setState(() {
      testing = true;
      widthIssue = null;
      message = null;
    });
    final document = _testDocument(context, state.role, settings);
    final outcome = await service.print(document, settingsOverride: settings);
    if (!mounted) return;
    setState(() {
      testing = false;
      widthIssue = switch (outcome) {
        Blocked(:final issues) =>
          issues
              .where(
                (issue) =>
                    issue.reason == PrintLayoutIssueReason.printerHeadTooNarrow,
              )
              .firstOrNull,
        _ => null,
      };
      message = printOutcomeMessage(outcome);
    });
  }

  Future<void> _choosePort(PrinterRole role) async {
    final transport = service.webSerialTransport;
    if (transport is! WebSerialPrintTransport) return;
    setState(() => choosingPort = true);
    try {
      final result = await transport.requestPort(role);
      if (!mounted || result == null) return;
      setState(() {
        vendorId = result.vendorId;
        productId = result.productId;
        message = _K.portChosen;
      });
    } catch (_) {
      if (mounted) setState(() => message = _K.discoveryFailed);
    } finally {
      if (mounted) setState(() => choosingPort = false);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<PrinterSettingsCubit, PrinterSettingsState>(
    listenWhen: (previous, state) =>
        previous.settings != state.settings ||
        previous.action != state.action ||
        previous.actionFailure != state.actionFailure,
    listener: (context, state) {
      if (state.saving) return;
      setState(() {
        widthIssue = null;
        if (state.actionFailure == null && state.settings != null) {
          _populate(state.settings!);
        }
        message = switch (state.actionFailure) {
          PrinterSettingsFailure.invalidSettings => _K.invalid,
          PrinterSettingsFailure.settingsWrite => _K.settingsSaveFailed,
          PrinterSettingsFailure.settingsReset => _K.settingsResetFailed,
          _ => switch (state.action) {
            PrinterSettingsAction.saved => _K.configured,
            PrinterSettingsAction.reset => _K.settingsReset,
            PrinterSettingsAction.none => null,
          },
        };
      });
    },
    builder: (context, state) {
      final cubit = context.read<PrinterSettingsCubit>();
      final loading = state.status == PrinterSettingsLoadStatus.loading;
      final busy = loading || state.saving || testing || choosingPort;
      final ready = state.status == PrinterSettingsLoadStatus.ready;
      return SettingsPageTemplate(
        titleKey: _K.settings,
        scope: _pickPrinterOption(
          {
            PrinterRole.label: _K.label.tr(context: context),
            PrinterRole.receipt: _K.receipt.tr(context: context),
            PrinterRole.document: _K.document.tr(context: context),
          },
          state.role,
          cubit.selectRole,
          busy: busy,
        ),
        sections: [
          if (loading || state.failure != null)
            AppPageSection(
              titleKey: _K.status,
              children: [
                if (loading)
                  const AppText(_K.loading)
                else
                  AppText(
                    state.failure == PrinterSettingsFailure.deviceDiscovery
                        ? _K.discoveryFailed
                        : _K.settingsReadFailed,
                  ),
                if (!loading)
                  AppButtonGroup(
                    buttons: [
                      AppButton(_K.reload, onPressed: busy ? null : cubit.load),
                    ],
                  ),
              ],
            ),
          if (ready) _devicesSection(context, state, busy: busy),
          if (ready && state.role != PrinterRole.label)
            _stationerySection(state.role, busy),
          if (ready || state.status == PrinterSettingsLoadStatus.failed)
            AppPageSection(
              titleKey: _K.settingsActions,
              children: [
                if (widthIssue case final issue?)
                  AppText.raw(
                    _K.printerHeadTooNarrow.tr(
                      context: context,
                      namedArgs: {
                        'page': issue.pageWidthDots.toString(),
                        'head': issue.headWidthDots.toString(),
                      },
                    ),
                  )
                else if (message case final current?)
                  AppText(current),
                AppButtonGroup(
                  buttons: [
                    if (ready) ...[
                      AppButton(
                        _K.apply,
                        onPressed: busy ? null : () => _save(context, state),
                        isLoading: state.saving,
                      ),
                      AppButton(
                        _K.test,
                        onPressed: busy
                            ? null
                            : () => _save(context, state, test: true),
                        variant: AppButtonVariant.outlined,
                        isLoading: testing,
                      ),
                    ],
                    if (context.watch<AccessCubit?>()?.can(
                          Permissions.printTemplates.manage,
                        ) ==
                        true)
                      AppButton(
                        _K.manage,
                        onPressed: busy
                            ? null
                            : () =>
                                  context.pushNamed(PrintRoutes.templates.name),
                        variant: AppButtonVariant.outlined,
                      ),
                    AppButton(
                      _K.reset,
                      onPressed: busy ? null : cubit.reset,
                      variant: AppButtonVariant.outlined,
                    ),
                  ],
                ),
              ],
            ),
        ],
      );
    },
  );
}
