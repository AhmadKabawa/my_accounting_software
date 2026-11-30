import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/cubit/categories_list/categories_list_cubit.dart';

/// Keeps the locally cached drill-in level synchronized with browser history.
class CategoriesParentRouteSync extends StatefulWidget {
  const CategoriesParentRouteSync({super.key, required this.child});

  final Widget child;

  @override
  State<CategoriesParentRouteSync> createState() =>
      _CategoriesParentRouteSyncState();
}

class _CategoriesParentRouteSyncState extends State<CategoriesParentRouteSync> {
  GoRouter? _router;
  bool _initialized = false;
  int? _lastParentId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context);
    if (!identical(router, _router)) {
      _router?.routeInformationProvider.removeListener(_syncFromRoute);
      _router = router;
      _router?.routeInformationProvider.addListener(_syncFromRoute);
    }
    _syncFromRoute();
  }

  void _syncFromRoute() {
    final uri = _router?.routeInformationProvider.value.uri;
    final parentId = int.tryParse(uri?.queryParameters['parent'] ?? '');
    if (_initialized && parentId == _lastParentId) return;

    _initialized = true;
    _lastParentId = parentId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<CategoriesListCubit>();
      if (cubit.state.query.parentId != parentId) {
        cubit.setParentId(parentId);
      }
    });
  }

  @override
  void dispose() {
    _router?.routeInformationProvider.removeListener(_syncFromRoute);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
