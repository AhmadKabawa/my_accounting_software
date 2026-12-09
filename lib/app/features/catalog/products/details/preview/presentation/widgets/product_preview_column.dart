import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/cubit/product_preview_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/cubit/product_preview_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/localization/preview_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_card.dart';

/// Responsive host: persistent on desktop, compact and collapsible on mobile.
class ProductPreviewColumn extends StatefulWidget {
  const ProductPreviewColumn({super.key, required this.isDesktop});

  final bool isDesktop;

  @override
  State<ProductPreviewColumn> createState() => _ProductPreviewColumnState();
}

class _ProductPreviewColumnState extends State<ProductPreviewColumn> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProductPreviewCubit, ProductPreviewState>(
        builder: (context, state) {
          final body = _buildBody(context, state);
          if (widget.isDesktop) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(
                  ProductPreviewKeys.columnTitle,
                  type: AppTextType.titleMedium,
                ),
                context.ui.spacing.gap(AppSpacing.sm),
                body,
              ],
            );
          }
          final data = state.data;
          final name = data?.name.trim() ?? '';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _MobilePreviewImage(data: data),
                  context.ui.spacing.gap(
                    AppSpacing.sm,
                    axis: Axis.horizontal,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppButton.raw(
                          name.isEmpty
                              ? ProductPreviewKeys.columnTitle.tr(context: context)
                              : name,
                          variant: AppButtonVariant.text,
                          expand: true,
                          icon: _expanded
                              ? AppIcons.chevronUp
                              : AppIcons.chevronDown,
                          onPressed: () =>
                              setState(() => _expanded = !_expanded),
                        ),
                        const AppText(
                          ProductPreviewKeys.columnDescription,
                          type: AppTextType.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_expanded)
                Padding(
                  padding: EdgeInsets.only(top: context.ui.spacing.sm),
                  child: body,
                ),
            ],
          );
        },
      );

}

Widget _buildBody(BuildContext context, ProductPreviewState state) {
    switch (state.status) {
      case ProductPreviewLoadStatus.loading:
        return AppCard(
          padding: AppSpacing.lg,
          child: const Center(child: AppLoadingIndicator()),
        );
      case ProductPreviewLoadStatus.error:
        return AppCard(
          padding: AppSpacing.lg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppText(ProductPreviewKeys.loadFailed),
              context.ui.spacing.gap(AppSpacing.sm),
              AppButton(
                ProductPreviewKeys.retry,
                variant: AppButtonVariant.secondary,
                onPressed: context.read<ProductPreviewCubit>().retry,
              ),
            ],
          ),
        );
      case ProductPreviewLoadStatus.ready:
        final data = state.data;
        return data == null
            ? const SizedBox.shrink()
            : ProductPreviewCard(data);
    }
  }
}

class _MobilePreviewImage extends StatelessWidget {
  const _MobilePreviewImage({required this.data});

  final ProductPreviewData? data;

  @override
  Widget build(BuildContext context) {
    final size = AppComponentSize.xLarge.of(context);
    final fallback = SizedBox.square(
      dimension: size,
      child: Center(child: AppIcon(
        AppIcons.image,
        size: AppIconSize.md,
        tone: AppIconTone.neutral,
      )),
    );
    final images = data?.productImages ?? const [];
    final url = images.isEmpty ? null : images.first.url;
    if (url == null || url.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md.of(context)),
      child: AppImage.square(
        url,
        size: size,
        semanticsLabel: images.first.altText ?? data?.name,
        errorWidget: fallback,
      ),
    );
  }
}
