part of 'admin_provision_page.dart';

extension _AdminProvisionFields on _AdminProvisionPageState {
  Widget _result(BuildContext context, String? id) => DetailPageTemplate(
    titleKey: AdminKeys.addUser,
    breadcrumb: adminBreadcrumb(
      context,
      users: true,
      current: AdminKeys.addUser,
    ),
    sections: [
      AppPageSection(
        children: [
          AppText(_error ?? (_completed ? AdminKeys.saved : AdminKeys.linked)),
          if (id == null)
            AppButton(AdminKeys.lookup, onPressed: _checking ? null : _lookup)
          else
            AppButton(
              AdminKeys.openUser,
              onPressed: () => context.pushReplacementNamed(
                AdminRoutes.user.name,
                pathParameters: {'id': id},
              ),
            ),
        ],
      ),
    ],
  );

  Widget _account(_Choices choices) => FormSection(
    children: [
      if (choices.party case final party?) AppText.raw(party.name),
      _field(_username, AdminKeys.username, required: true),
      if (choices.party == null) _field(_name, AdminKeys.name, required: true),
      _field(_email, AdminKeys.email),
      _field(_phone, AdminKeys.phone),
      _field(_job, AdminKeys.job),
    ],
  );

  Widget _field(
    TextEditingController controller,
    AdminKeys label, {
    bool required = false,
  }) => AppTextField(
    controller: controller,
    labelKey: label,
    helperKey: label == AdminKeys.username && _usernameError ? _error : null,
    isRequired: required,
    textDirection: label == AdminKeys.username ? TextDirection.ltr : null,
    onChanged: (_) => _change(() {}),
  );

  Widget _branchFields(_Choices choices) => FormSection(
    children: [
      AdminBranchFields(
        choices: choices.branches.where((branch) => branch.active).toList(),
        grants: _grants,
        onChanged: (grant) => _change(() {
          _grants[grant.id] = grant;
          if (!grant.view && _home == grant.id) _home = null;
        }),
      ),
      if (_grants.values.any((grant) => grant.view))
        CoreEntityPickerField<int>(
          label: AdminKeys.home.tr(context: context),
          selected: [if (_home case final home?) home],
          options: [
            for (final branch in choices.branches)
              if (_grants[branch.id]?.view ?? false)
                AppEntityOption(value: branch.id, label: branch.name),
          ],
          onChanged: (ids) => _change(() => _home = ids.firstOrNull),
        ),
    ],
  );

  Widget _summary(_Choices choices) => AppDetailFields(
    fields: [
      AppDetailField(
        AdminKeys.username,
        adminText(AdminProvision.normalizeUsername(_username.text)),
      ),
      AppDetailField(
        AdminKeys.name,
        adminText(choices.party?.name ?? _name.text.trim()),
      ),
      AppDetailField(
        AdminKeys.roles,
        adminText(_draft(choices).roles.map((role) => role.name).join(', ')),
      ),
      for (final branch in choices.branches)
        if (_grants[branch.id]?.view ?? false)
          AppDetailField(
            AdminKeys.branch,
            FormSection(
              children: [
                AppText.raw(branch.name),
                AppText(
                  _grants[branch.id]!.operate
                      ? AdminKeys.operate
                      : AdminKeys.view,
                ),
              ],
            ),
          ),
    ],
  );
}
