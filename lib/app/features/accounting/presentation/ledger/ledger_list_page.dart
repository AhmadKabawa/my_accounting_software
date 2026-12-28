import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../domain/ledger_failure_keys.dart';
import '../../domain/ledger_models.dart';
import '../../domain/ledger_query.dart';
import '../../domain/ledger_repository.dart';
import '../localization/ledger_keys.dart';
import 'ledger_access.dart';
import 'ledger_list_config.dart';
import 'ledger_list_cubit.dart';
import 'ledger_list_filters.dart';
import 'ledger_widgets.dart';

class LedgerListPage extends StatefulWidget {
  const LedgerListPage({super.key, required this.kind, required this.query,
    required this.repository, required this.createJournal, required this.createPeriod});
  final LedgerKind kind;
  final LedgerQuery query;
  final LedgerRepository repository;
  final JournalListCubit Function(LedgerQuery) createJournal;
  final PeriodListCubit Function(LedgerQuery) createPeriod;

  @override
  State<LedgerListPage> createState() => _LedgerListPageState();
}

class _LedgerListPageState extends State<LedgerListPage> {
  late LedgerQuery _url = widget.query;
  late LedgerQuery _initial = widget.query;
  late LedgerLookups _lookups = const LedgerLookups([], loading: true);
  int _version = 0;
  LedgerReadScope? _optionScope;
  Widget? _authorizedList;
  bool get _journal => widget.kind == LedgerKind.journal;
  String get _path => _journal ? '/accounting/journal' : '/accounting/periods';

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  @override
  void didUpdateWidget(covariant LedgerListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _url || oldWidget.kind != widget.kind) {
      _url = widget.query;
      _initial = widget.query;
    }
  }

  void _onAccess(AccessState state) {
    if (state.status == AccessStatus.loading) return;
    if (!state.isReady) {
      ++_version;
      _optionScope = null;
      return;
    }
    final scope = LedgerAccess.readScope(state, LedgerAccess.periodRead);
    if (scope != _optionScope ||
        (scope == null && _lookups.error != LedgerFailureKeys.forbidden)) {
      _loadOptions();
    }
  }

  Future<void> _loadOptions() async {
    if (!mounted) return;
    final version = ++_version;
    final access = context.read<AccessCubit>();
    final scope = LedgerAccess.readScope(access.state, LedgerAccess.periodRead);
    _optionScope = scope;
    if (scope == null) {
      setState(() => _lookups = const LedgerLookups([], error: LedgerFailureKeys.forbidden));
      return;
    }
    setState(() => _lookups = const LedgerLookups([], loading: true));
    final result = await widget.repository.periodOptions();
    if (!mounted || version != _version ||
        (access.state.status != AccessStatus.loading &&
            LedgerAccess.readScope(access.state, LedgerAccess.periodRead) != scope)) return;
    setState(() => _lookups = result.fold(
      (f) => LedgerLookups([], error: f.messageKey, retry: _loadOptions),
      LedgerLookups.new,
    ));
  }

  void _change(LedgerQuery query) {
    final next = LedgerQuery.fromUri(query.parameters, widget.kind);
    if (_url == next || !mounted) return;
    _url = next;
    context.go(Uri(path: _path, queryParameters: next.parameters.isEmpty ? null : next.parameters).toString());
  }

  @override
  Widget build(BuildContext context) => BlocListener<AccessCubit, AccessState>(
    listener: (_, state) => _onAccess(state),
    child: BlocBuilder<AccessCubit, AccessState>(
      builder: (context, access) {
        final title = _journal ? LedgerKeys.journal : LedgerKeys.periods;
        final scope = LedgerAccess.readScope(
          access, _journal ? LedgerAccess.journalRead : LedgerAccess.periodRead,
        );
        if (scope != null) {
          final key = ValueKey((scope, widget.kind, _initial));
          _authorizedList = _journal
              ? CrudListScreen<JournalEntry, LedgerQuery, JournalListCubit, PagedMutationKind>(
                  key: key, config: journalConfig(() => widget.createJournal(_initial), _lookups, _change))
              : CrudListScreen<FiscalPeriod, LedgerQuery, PeriodListCubit, PagedMutationKind>(
                  key: key, config: periodConfig(() => widget.createPeriod(_initial), _lookups, _change, _loadOptions));
        } else if (access.status != AccessStatus.loading) {
          _authorizedList = null;
        }
        return Visibility(
          visible: scope != null,
          maintainState: true,
          replacement: DetailPageTemplate(titleKey: title, sections: const [],
            breadcrumb: ledgerBreadcrumb(context, title),
            state: access.status == AccessStatus.loading ? AppPageState.loading : AppPageState.error,
            errorKey: LedgerFailureKeys.forbidden),
          child: _authorizedList ?? const SizedBox.shrink(),
        );
      },
    ),
  );
}
