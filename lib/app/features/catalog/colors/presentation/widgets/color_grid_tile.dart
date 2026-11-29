import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/entity/catalog_color.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/localization/colors_keys.dart';

class ColorGridTile extends StatelessWidget {
  const ColorGridTile(this.color, {super.key});

  final CatalogColor color;

  @override
  Widget build(BuildContext context) => CrudCard(
    title: color.name,
    subtitle: color.code,
    image: AppColorSwatch(hex: color.hexCode, size: AppIconSize.xl),
    info: [
      CrudCardInfo(
        label: ColorsKeys.hexCode,
        value: color.hexCode ?? CommonKeys.noValue.tr(context: context),
      ),
    ],
    status: AppStatusBadge(
      isActive: color.isActive,
      activeLabel: ColorsKeys.active,
      inactiveLabel: ColorsKeys.inactive,
    ),
  );
}
