part of 'pricing_rule_v2_editor_dialog.dart';

extension _PricingRuleV2EditorDialogForm on _PricingRuleV2EditorDialogState {
  _FormValues _capture() => _FormValues(
    name: _name.text, code: _code.text, priority: _priority.text,
    notes: _notes.text, status: _status, forced: _forced, from: _from, to: _to,
    lines: {
      for (final entry in _lines.entries)
        entry.key: (
          entry.value.included, entry.value.method, entry.value.percentage.text,
          entry.value.basis, entry.value.rounding.text, entry.value.active,
        ),
    },
    targets: {
      for (final entry in _targets.entries) entry.key: {...entry.value},
    },
  );

  void _apply(_FormValues values) {
    _name.text = values.name;
    _code.text = values.code;
    _priority.text = values.priority;
    _notes.text = values.notes;
    for (final entry in values.lines.entries) {
      final line = _lines[entry.key]!;
      final (included, method, percentage, basis, rounding, active) = entry.value;
      line..included = included..method = method..basis = basis..active = active;
      line.percentage.text = percentage;
      line.rounding.text = rounding;
    }
    setState(() {
      _status = values.status;
      _forced = values.forced;
      _from = values.from;
      _to = values.to;
      for (final entry in values.targets.entries) {
        _targets[entry.key] = {...entry.value};
      }
      _validationKey = null;
      _serverError = null;
    });
  }

  VoidCallback _restore() {
    final previous = _capture();
    _apply(_initial);
    return () {
      if (mounted) _apply(previous);
    };
  }

  void _fail(AppKey key) {
    setState(() => _validationKey = key);
    _revealError();
  }

  void _revealError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = _errorAnchor.currentContext;
      if (anchor != null) Scrollable.ensureVisible(anchor);
    });
  }


  Future<void> _save() async {
    if (_saving || _readOnly) return;
    final priority = int.tryParse(_priority.text.trim());
    if (!_system && _name.text.trim().isEmpty) {
      _fail(PricingKeys.required); return;
    }
    if (!_system && priority == null) {
      _fail(PricingKeys.invalidPriority); return;
    }
    if (!_system && _from != null && _to != null && !_to!.isAfter(_from!)) {
      _fail(PricingKeys.ruleDateValidation); return;
    }
    final lines = <PricingRuleLine>[];
    for (final entry in _lines.entries) {
      final draft = entry.value;
      if (!draft.included) continue;
      final percentage = num.tryParse(draft.percentage.text.trim());
      if (percentage == null || percentage < 0 || (draft.method == 'margin' && percentage >= 100)) {
        _fail(PricingKeys.ruleLineValidation); return;
      }
      lines.add(PricingRuleLine(priceListId: entry.key, calculationMethod: draft.method,
        percentage: percentage, costBasis: draft.basis,
        roundingIncrement: num.tryParse(draft.rounding.text.trim()), isActive: draft.active));
    }
    final targets = <PricingRuleTarget>[];
    for (final type in _targetTypes) {
      final options = widget.lookups[_lookupName(type)] ?? const <PricingLookupOption>[];
      for (final id in _targets[type] ?? const <int>{}) {
        final existing = widget.rule?.targets.where((t) => t.targetType == type && t.targetId == id).firstOrNull;
        final label = options.where((o) => o.id == id).firstOrNull?.label ?? existing?.targetName;
        targets.add(PricingRuleTarget(id: existing?.id, targetType: type, targetId: id,
          targetName: label, isActive: existing?.isActive ?? true));
      }
    }
    if (widget.lockedProductId != null) {
      targets.removeWhere((target) => target.targetType != 'product' || target.targetId != widget.lockedProductId);
      if (targets.isEmpty) {
        targets.add(PricingRuleTarget(targetType: 'product', targetId: widget.lockedProductId!));
      }
    }
    final targetBlock = pricingRuleTargetEditBlock(
      isSystem: _system,
      existingTargets: widget.rule?.targets.length ?? 0,
      remainingTargets: targets.length,
    );
    if (targetBlock == PricingRuleTargetEditBlock.systemRule) {
      _fail(PricingKeys.ruleSystemReadOnly); return;
    }
    if (targetBlock == PricingRuleTargetEditBlock.lastTarget) {
      _fail(PricingKeys.ruleLastTargetBlocked); return;
    }
    if (!_system && _status == 'active' && (targets.isEmpty || !lines.any((line) => line.isActive))) {
      _fail(PricingKeys.ruleValidationActive); return;
    }
    setState(() { _saving = true; _serverError = null; _validationKey = null; });
    final previous = widget.rule;
    final draft = PricingRule(
      id: previous?.id, code: _system ? previous?.code : _code.text.trim(),
      name: _system ? previous!.name : _name.text.trim(), notes: _notes.text,
      status: _system ? previous!.status : _status, priority: _system ? previous!.priority : priority!,
      isForced: _system ? previous!.isForced : _forced, isSystem: _system,
      validFrom: _system ? previous!.validFrom : _from, validTo: _system ? previous!.validTo : _to,
      lines: lines, targets: _system ? previous!.targets : targets,
    );
    final result = await _formCubit.save(draft);
    if (!mounted) return;
    result.fold(
      (failure) {
        setState(() {
          _saving = false;
          _serverError = failure is PricingRuleServerFailure ? failure.serverMessage : failure.messageKey.tr(context: context);
        });
        _revealError();
      },
      (savedRule) {
        final savedId = savedRule.id;
        if (savedId == null || savedId <= 0) {
          setState(() {
            _saving = false;
            _serverError = PricingKeys.ruleSaveMissingId.tr(context: context);
          });
          return;
        }
        Navigator.of(context).pop(savedId);
      },
    );
  }


  String _lookupName(String type) => switch (type) {
    'product' => 'products',
    'category' => 'categories',
    'tag' => 'tags',
    'brand' => 'brands',
    _ => 'product_types',
  };
}

class _FormValues {
  const _FormValues({
    required this.name, required this.code, required this.priority,
    required this.notes, required this.status, required this.forced,
    required this.from, required this.to, required this.lines,
    required this.targets,
  });

  final String name, code, priority, notes, status;
  final bool forced;
  final DateTime? from, to;
  final Map<int, (bool, String, String, String, String, bool)> lines;
  final Map<String, Set<int>> targets;

  /// Comparable form of every value, independent of selection order.
  String get signature => [
    name, code, priority, notes, status, forced, from, to, lines,
    for (final entry in targets.entries) (entry.key, entry.value.toList()..sort()),
  ].toString();
}
