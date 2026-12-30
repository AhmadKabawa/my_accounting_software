import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import './audit_keys.dart';
import '../domain/audit_query.dart';

class AuditFilters extends StatefulWidget {
  const AuditFilters({super.key, required this.query, required this.apply});
  final AuditQuery query;
  final ValueChanged<AuditQuery> apply;
  @override
  State<AuditFilters> createState() => _FiltersState();
}

class _FiltersState extends State<AuditFilters> {
  late final user = TextEditingController(text: widget.query.user),
      entity = TextEditingController(text: widget.query.entity);
  static final uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  @override
  void didUpdateWidget(AuditFilters oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query.user != widget.query.user)
      user.text = widget.query.user ?? '';
    if (oldWidget.query.entity != widget.query.entity)
      entity.text = widget.query.entity ?? '';
  }

  @override
  void dispose() {
    user.dispose();
    entity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.query;
    final id = user.text.trim(), type = entity.text.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: context.ui.spacing.sm,
      children: [
        CoreEntityPickerField<String>.fromSource(
          label: AuditKeys.kind.tr(context: context),
          selected: [if (q.kind != null) q.kind!],
          source: EntityPickerSource<String>(
            unknownItemLabel: AuditKeys.all.tr(context: context),
            options: [
              for (final e in AuditKeys.actions.entries)
                AppEntityOption(
                  value: e.key,
                  label: e.value.tr(context: context),
                ),
            ],
          ),
          onChanged: (v) => widget.apply(q.change(kind: (v.firstOrNull,))),
        ),
        AppTextField(
          controller: user,
          labelKey: AuditKeys.user,
          onChanged: (_) => setState(() {}),
        ),
        AppTextField(
          controller: entity,
          labelKey: AuditKeys.entity,
          onChanged: (_) => setState(() {}),
        ),
        AppButton(
          AuditKeys.filter,
          onPressed: id.isNotEmpty && !uuid.hasMatch(id)
              ? null
              : () => widget.apply(
                  q.change(
                    user: (id.isEmpty ? null : id,),
                    entity: (type.isEmpty ? null : type,),
                  ),
                ),
        ),
      ],
    );
  }
}
