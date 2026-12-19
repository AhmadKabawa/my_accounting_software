part of 'size_sizes_list_config.dart';

Widget _card(BuildContext context, CatalogSize size) => CrudCard(
  title: size.name,
  subtitle: size.code,
  subtitleDirection: TextDirection.ltr,
  status: AppStatusBadge(
    isActive: size.isActive,
    activeLabel: SizeSystemsKeys.active,
    inactiveLabel: SizeSystemsKeys.inactive,
  ),
  info: [
    CrudCardInfo(
      label: SizeSystemsKeys.numericValue,
      value:
          size.numericValue?.toString() ??
          CommonKeys.noValue.tr(context: context),
    ),
    CrudCardInfo(
      label: SizeSystemsKeys.sortOrder,
      value: size.sortOrder.toString(),
    ),
    CrudCardInfo(
      label: SizeSystemsKeys.productCount,
      value:
          size.productCount?.toString() ??
          CommonKeys.noValue.tr(context: context),
    ),
  ],
);
