import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/localization/size_systems_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/sizes/domain/entity/catalog_size.dart';

Widget sizeSizesCardListConfig(BuildContext context, CatalogSize size) =>
    CrudCard(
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
