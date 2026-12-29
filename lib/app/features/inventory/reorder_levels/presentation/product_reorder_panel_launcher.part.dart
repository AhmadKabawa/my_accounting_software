part of 'product_reorder_policy_screen.dart';

Future<void> showProductReorderPolicy(
  BuildContext context, {
  required ProductReorderRepository repository,
  required AccessCubit access,
  required int productId,
  required String productName,
  int? warehouseId,
  VoidCallback? onSaved,
}) async {
  final user = access.state.snapshot?.userId;
  bool canRead() =>
      access.state.isReady &&
      access.state.snapshot?.userId == user &&
      ReorderScope(access.state.snapshot).can(ReorderScope.read);
  if (!canRead()) return;
  await WorkPanelHost.showSheet<void>(
    context,
    allowDismiss: false,
    allowDrag: false,
    builder: (context) => Padding(
      padding: MediaQuery.viewInsetsOf(context),
      child: BlocProvider(
        create: (_) => ProductReorderCubit(
          repository: repository,
          productId: productId,
          initialWarehouse: warehouseId,
          createRequestId: CountDraft.newUuid,
          canOperate: (id) =>
              canRead() && ReorderScope(access.state.snapshot).writes(id),
        )..open(),
        child: _ProductReorderPanel(
          access: access,
          canRead: canRead,
          productName: productName,
          onSaved: onSaved,
        ),
      ),
    ),
  );
}
