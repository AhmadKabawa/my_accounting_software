import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_big_number_input.dart';
import 'pos_controller.dart';
import 'pos_open_sessions.dart';
import 'pos_widgets.dart';

part 'pos_shift_open_sections.part.dart';

class PosShiftOpen extends StatelessWidget {
  const PosShiftOpen({
    super.key,
    required this.controller,
    required this.onClose,
  });

  final PosController controller;
  final ValueChanged<PosShiftSession> onClose;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: controller.access,
    builder: (context, access) {
      if (access.status == AccessStatus.failure) {
        return InlineBanner(
          messageKey: access.failure?.messageKey ?? PosKeys.error,
          variant: InlineBannerVariant.error,
        );
      }
      if (!access.isReady) return const Center(child: AppLoadingIndicator());
      final branch = access.selectedBranchId;
      final user = access.snapshot?.userId;
      final allowed = controller.allowed;
      return _ShiftOpeningForm(
        key: ValueKey((controller, branch, user, allowed)),
        controller: controller,
        branch: branch,
        user: user,
        terminals: [
          for (final terminal in access.snapshot!.posTerminals)
            if (terminal.branchId == branch) terminal,
        ],
        onClose: onClose,
      );
    },
  );
}

class _ShiftOpeningForm extends StatefulWidget {
  const _ShiftOpeningForm({
    required super.key,
    required this.controller,
    required this.branch,
    required this.user,
    required this.terminals,
    required this.onClose,
  });

  final PosController controller;
  final int? branch;
  final String? user;
  final List<AccessPosTerminal> terminals;
  final ValueChanged<PosShiftSession> onClose;

  @override
  State<_ShiftOpeningForm> createState() => _ShiftOpeningFormState();
}

class _ShiftOpeningFormState extends State<_ShiftOpeningForm> {
  PosController get c => widget.controller;

  int? _terminal;
  String? _uuid;
  final _counts = <int, TextEditingController>{};
  bool _loading = false;
  AppKey? _currencyError;
  bool _amountError = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _choosePreferred();
  }

  @override
  void didUpdateWidget(covariant _ShiftOpeningForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_terminal != null && !widget.terminals.any((t) => t.id == _terminal)) {
      _request++;
      _terminal = null;
      _disposeCounts();
    }
    if (_terminal == null && !c.busy && widget.terminals.isNotEmpty) {
      _choosePreferred();
    }
  }

  void _choosePreferred() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          widget.terminals.isEmpty ||
          !c.allowed ||
          c.sessions.any((s) => s.cashierUserId == widget.user)) {
        return;
      }
      if (_terminal case final id? when _canUse(id)) return;
      final preferred = widget.terminals.firstWhere(
        (terminal) => terminal.isDefault,
        orElse: () => widget.terminals.first,
      );
      _choose(preferred.id);
    });
  }

  bool _canUse(int id) {
    final access = c.access.state;
    return access.isReady &&
        c.allowed &&
        access.selectedBranchId == widget.branch &&
        access.snapshot?.userId == widget.user &&
        access.snapshot!.posTerminals.any(
          (terminal) => terminal.id == id && terminal.branchId == widget.branch,
        );
  }

  bool _current(int request, int id) =>
      mounted && request == _request && _canUse(id);

  void _disposeCounts() {
    for (final controller in _counts.values) {
      controller.dispose();
    }
    _counts.clear();
  }

  Future<void> _choose(int id) async {
    if (!_canUse(id) || c.busy) return;
    if (id == _terminal && (_loading || _counts.isNotEmpty)) return;
    final request = ++_request;
    FocusScope.of(context).unfocus();
    setState(() {
      if (_terminal != id) _uuid = posUuid();
      _terminal = id;
      _disposeCounts();
      _loading = true;
      _currencyError = null;
      _amountError = false;
    });
    try {
      final rows = await c.repo.openingCurrencies(id);
      if (!_current(request, id)) return;
      setState(() {
        for (final row in rows) {
          _counts.putIfAbsent(
            row.currencyId,
            () => TextEditingController(text: '0'),
          );
        }
      });
    } catch (error) {
      if (!_current(request, id)) return;
      setState(
        () => _currencyError = error is Failure
            ? error.messageKey
            : PosKeys.openingCurrenciesFailed,
      );
    } finally {
      if (_current(request, id)) setState(() => _loading = false);
    }
  }

  Future<void> _open() async {
    final terminal = _terminal;
    final uuid = _uuid;
    if (c.sessions.any((session) => session.cashierUserId == widget.user)) {
      return;
    }
    if (terminal == null ||
        uuid == null ||
        !_canUse(terminal) ||
        c.busy ||
        _loading ||
        _counts.isEmpty) {
      return;
    }
    try {
      final opening = <PosJson>[
        for (final entry in _counts.entries)
          {
            'currency_id': entry.key,
            'amount': posDecimal(posNumber(entry.value.text)).toString(),
          },
      ];
      if (opening.any((row) => posDecimal(row['amount']).sign < 0)) {
        throw const FormatException();
      }
      if (_amountError) setState(() => _amountError = false);
      FocusScope.of(context).unfocus();
      await c.open(terminal, opening, uuid);
    } on FormatException {
      if (mounted) setState(() => _amountError = true);
    }
  }

  @override
  void dispose() {
    _disposeCounts();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = c.sessions.where((s) => s.branchId == widget.branch);
    final own = visible.where((s) => s.cashierUserId == widget.user);
    final other = visible.where((s) => s.cashierUserId != widget.user);
    final hasOwnShift = c.sessions.any((s) => s.cashierUserId == widget.user);
    final startAllowed = !hasOwnShift && c.allowed;
    final canChoose = startAllowed && widget.terminals.isNotEmpty;
    final selected = widget.terminals.any((t) => t.id == _terminal);
    final spacing = context.ui.spacing;
    return Center(
      child: SizedBox(
        width: AppComponentSize.posShiftWidth.of(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(bottom: spacing.md),
                children: [
                  if (visible.isNotEmpty)
                    PosOpenSessions(
                      c: c,
                      sessions: [...own, ...other],
                      user: widget.user,
                      onClose: widget.onClose,
                    ),
                  if (visible.isEmpty && !startAllowed && c.notice == null)
                    const InlineBanner(messageKey: PosKeys.noResults),
                  if (startAllowed && widget.terminals.isEmpty)
                    const InlineBanner(messageKey: PosKeys.noAssignment),
                  if (canChoose) ...[
                    AppCard(child: _terminalChoices(context)),
                    if (selected) ...[
                      spacing.gap(AppSpacing.md),
                      _openingBalances(context, _terminal!),
                    ],
                  ],
                ],
              ),
            ),
            if (canChoose) ...[
              if (_amountError)
                const InlineBanner(
                  messageKey: PosKeys.invalidAmount,
                  variant: InlineBannerVariant.error,
                ),
              Padding(
                padding: context.ui.padding.symmetric(vertical: AppSpacing.sm),
                child: FormActionBar(
                  onSave: _open,
                  saveLabelKey: PosKeys.open,
                  saving: c.busy,
                  saveEnabled: selected && !_loading && _counts.isNotEmpty,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
