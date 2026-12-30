import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/wizard_scaffold/wizard_scaffold.dart';

import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';
import 'admin_keys.dart';
import 'admin_secret.dart';
import 'admin_widgets.dart';
import 'routing/admin_routes.dart';

part 'admin_provision_fields.part.dart';

class AdminProvisionPage extends StatefulWidget {
  const AdminProvisionPage({
    super.key,
    required this.repository,
    required this.access,
    this.source,
    this.partyId,
  });
  final AdminRepository repository;
  final AccessCubit access;
  final AdminPartySource? source;
  final int? partyId;

  @override
  State<AdminProvisionPage> createState() => _AdminProvisionPageState();
}

class _AdminProvisionPageState extends State<AdminProvisionPage> {
  final _username = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _job = TextEditingController();
  final _grants = <int, AdminBranchGrant>{};
  Set<int> _roles = {};
  int? _home;
  int _step = 0;
  bool _dirty = false, _checking = false, _completed = false;
  AdminKeys? _error;
  String? _pendingUsername, _accountId;
  late Future<_Choices> _choices = _load();

  Future<_Choices> _load() async {
    final results = await Future.wait<Object?>([
      widget.repository.roleChoices(),
      widget.repository.branchChoices(),
      if (widget.source case final source?)
        widget.repository.party(source, widget.partyId!),
    ]);
    return (
      roles: results[0]! as List<AdminRole>,
      branches: results[1]! as List<AdminChoice>,
      party: results.length == 3 ? results[2] as AdminParty : null,
    );
  }

  @override
  void dispose() {
    for (final controller in [_username, _name, _email, _phone, _job]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<AdminRole> _availableRoles(_Choices choices) => [
    for (final role in choices.roles)
      if (role.active &&
          adminCanAssignRole(widget.access, role) &&
          (widget.source != AdminPartySource.owner ||
              role.isSuper ||
              role.code == 'MANAGER'))
        role,
  ];

  AdminProvision _draft(_Choices choices) => AdminProvision(
    username: AdminProvision.normalizeUsername(_username.text),
    name: _name.text,
    roles: _availableRoles(
      choices,
    ).where((role) => _roles.contains(role.id)).toList(),
    branches: _grants.values.where((grant) => grant.view).toList(),
    partyId: choices.party?.id,
    email: _email.text,
    phone: _phone.text,
    job: _job.text,
    homeBranch: _home,
  );

  void _change(VoidCallback mutate) => setState(() {
    mutate();
    _dirty = true;
    _error = null;
  });

  Future<bool> _validate(_Choices choices, int index) async {
    final draft = _draft(choices);
    final issue = switch (index) {
      0 when !AdminProvision.usernamePattern.hasMatch(draft.username) =>
        AdminIssue.badUsername,
      0 when choices.party == null && draft.name.trim().isEmpty =>
        AdminIssue.invalid,
      1 when draft.roles.isEmpty => AdminIssue.invalid,
      >= 2 => draft.validate(
        isSuper: adminIsSuper(widget.access),
        owner: widget.source == AdminPartySource.owner,
        activeBranches: choices.branches
            .where((branch) => branch.active)
            .map((branch) => branch.id)
            .toSet(),
        activeRoles: _availableRoles(choices).map((role) => role.id).toSet(),
      ),
      _ => null,
    };
    if (issue == null) return true;
    setState(() => _error = AdminKeys.issue(issue));
    return false;
  }

  Future<void> _submit(_Choices choices) async {
    final actor = widget.access.state.snapshot?.userId;
    if (actor == null ||
        !widget.access.can(AdminRoutes.permission) ||
        !await _validate(choices, _step)) {
      return;
    }
    if (!mounted ||
        widget.access.state.snapshot?.userId != actor ||
        !widget.access.can(AdminRoutes.permission) ||
        _pendingUsername != null) {
      return;
    }
    final draft = _draft(choices);
    final temporaryPassword = generateAdminPassword();
    try {
      final id = await widget.repository.provision(draft, temporaryPassword);
      if (!mounted ||
          widget.access.state.snapshot?.userId != actor ||
          !widget.access.can(AdminRoutes.permission)) {
        return;
      }
      setState(() {
        _accountId = id;
        _pendingUsername = id == null ? draft.username : null;
        _completed = true;
        _dirty = false;
      });
      await revealAdminPassword(
        context,
        widget.access,
        actor,
        temporaryPassword,
      );
    } on AdminIssue catch (issue) {
      if (!mounted) return;
      setState(() {
        _error = AdminKeys.issue(issue);
        if (issue == AdminIssue.badUsername ||
            issue == AdminIssue.usernameTaken)
          _step = 0;
        if (issue == AdminIssue.uncertain) _pendingUsername = draft.username;
      });
    }
  }

  bool get _usernameError =>
      _step == 0 &&
      (_error == AdminKeys.badUsername || _error == AdminKeys.usernameTaken);

  Future<void> _lookup() async {
    final username = _pendingUsername;
    if (username == null ||
        _checking ||
        !widget.access.can(AdminRoutes.permission)) {
      return;
    }
    setState(() => _checking = true);
    try {
      final user = await widget.repository.userByUsername(username);
      if (!mounted) return;
      setState(() {
        _accountId = user?.id;
        _error = user == null ? AdminKeys.notFoundYet : AdminKeys.found;
        if (user != null) _dirty = false;
      });
    } on AdminIssue catch (error) {
      if (mounted) setState(() => _error = AdminKeys.issue(error));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _choices,
    builder: (context, state) {
      final choices = state.data;
      if (choices == null) {
        return DetailPageTemplate(
          titleKey: AdminKeys.addUser,
          sections: const [],
          breadcrumb: adminBreadcrumb(
            context,
            users: true,
            current: AdminKeys.addUser,
          ),
          state: state.hasError ? AppPageState.error : AppPageState.loading,
          errorKey: AdminKeys.issue(state.error),
          onRetry: () => setState(() => _choices = _load()),
        );
      }
      final id = _accountId ?? choices.party?.accountId;
      if (id != null || _completed) return _result(context, id);
      return WizardScaffold(
        titleKey: AdminKeys.addUser,
        steps: const [
          AppStep(label: AdminKeys.account),
          AppStep(label: AdminKeys.roles),
          AppStep(label: AdminKeys.branches),
          AppStep(label: AdminKeys.summary),
        ],
        currentIndex: _step,
        onStepChanged: (index) {
          if (_pendingUsername == null) {
            setState(() {
              _step = index;
              _error = null;
            });
          }
        },
        validateStep: (index) => _validate(choices, index),
        onFinish: () => _submit(choices),
        dirty: _dirty,
        canAdvance: _pendingUsername == null,
        saving: _checking,
        backLabelKey: AdminKeys.back,
        nextLabelKey: AdminKeys.next,
        finishLabelKey: AdminKeys.create,
        stepBuilder: (_, index) => FormSection(
          children: [
            if (_error case final error? when !_usernameError) AppText(error),
            if (_pendingUsername != null)
              AppButton(AdminKeys.lookup, onPressed: _checking ? null : _lookup)
            else
              switch (index) {
                0 => _account(choices),
                1 => AdminRolePicker(
                  choices: _availableRoles(choices),
                  selected: _roles,
                  onChanged: (roles) => _change(() => _roles = roles),
                ),
                2 => _branchFields(choices),
                _ => _summary(choices),
              },
          ],
        ),
      );
    },
  );
}

typedef _Choices = ({
  List<AdminRole> roles,
  List<AdminChoice> branches,
  AdminParty? party,
});
