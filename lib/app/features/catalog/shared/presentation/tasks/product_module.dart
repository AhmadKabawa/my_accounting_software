import 'package:flutter/widgets.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import '../../domain/product_context.dart';
import '../../domain/variant_scope.dart';

class ProductModuleRequest {
  const ProductModuleRequest({
    required this.product,
    required this.initialScope,
    required this.readOnly,
    required this.controller,
    required this.invalidate,
    required this.onClose,
    this.header,
    this.onScopeChanged,
    this.activity,
    this.canEditModule,
    this.openScoped,
  });
  final ProductContext product;
  final VariantScope<int> initialScope;
  final bool readOnly;
  final WorkPanelController<VariantScope<int>> controller;
  final VoidCallback invalidate;
  final VoidCallback onClose;
  final Widget Function(bool busy)? header;
  final ValueChanged<VariantScope<int>>? onScopeChanged;
  final Widget? activity;
  final bool Function(String moduleId)? canEditModule;
  final void Function(String moduleId, Set<int> ids)? openScoped;
}

class ProductModule {
  const ProductModule({
    required this.id,
    required this.title,
    required this.view,
    required this.act,
    required this.scopes,
    required this.load,
    required this.buildPanel,
    required this.activityModule,
    this.available = true,
    this.readOnly = false,
  });
  final String id;
  final AppKey title;
  final Permission view;
  final Permission act;
  final Set<VariantScopeKind> scopes;
  final Future<Either<Failure, Object?>> Function(int productId) load;
  final Widget Function(ProductModuleRequest request, Object? data) buildPanel;
  final String activityModule;
  final bool available;
  final bool readOnly;
}

class ProductModuleRegistry {
  final Map<String, ProductModule> _modules = {};
  void register(ProductModule module) {
    if (_modules.containsKey(module.id))
      throw StateError('Duplicate product module');
    _modules[module.id] = module;
  }

  Iterable<ProductModule> visible(bool Function(Permission) can) =>
      _modules.values.where((module) => module.available && can(module.view));
  ProductModule? resolve(String id, bool Function(Permission) can) =>
      visible(can).where((module) => module.id == id).firstOrNull;
}
