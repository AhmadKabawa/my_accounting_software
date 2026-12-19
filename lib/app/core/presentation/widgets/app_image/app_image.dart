// ─────────────────────────────────────────────────────────────────
// app_image.dart
//
// Widget احترافي للصور يدعم:
// ✅ Asset + Network
// ✅ أشكال مختلفة: rectangle, rounded, circle
// ✅ Loading shimmer + Error fallback
// ✅ Hero animation جاهزة
// ✅ Aspect ratio control
// ✅ onTap
// ✅ تحكم كامل بالأبعاد من المستخدم
// ─────────────────────────────────────────────────────────────────

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';

// ─────────────────────────────────────────────────────────────────
// app_image_shape.dart
//
// أشكال الصور المدعومة:
// ✅ rectangle - مستطيل عادي
// ✅ rounded - مستطيل بزوايا دائرية
// ✅ circle - دائري
// ─────────────────────────────────────────────────────────────────

enum AppImageShape {
  /// مستطيل عادي بدون زوايا دائرية
  rectangle,

  /// مستطيل بزوايا دائرية (تحدد عن طريق borderRadius)
  rounded,

  /// شكل دائري (مثالي للصور الشخصية/Avatars)
  circle;

  /// تحقق إذا كان الشكل دائرياً
  bool get isCircle => this == circle;

  /// تحقق إذا كان الشكل مدوراً
  bool get isRounded => this == rounded;

  /// تحقق إذا كان الشكل مستطيلاً عادياً
  bool get isRectangle => this == rectangle;
}

class AppImage extends StatelessWidget {
  // ───────────────────────────────────────────────────────────────
  // DATA
  // ───────────────────────────────────────────────────────────────

  final String path;
  final Uint8List? memoryBytes;
  final bool isNetwork;
  final double? width; // العرض (يمكن أن null ويتكيف)
  final double? height; // الارتفاع (يمكن أن null ويتكيف)
  final AppImageShape shape;
  final double?
  borderRadius; // Explicit override; otherwise resolved from the responsive token.
  final AppComponentSize? _defaultWidth;
  final AppComponentSize? _defaultHeight;
  final AppRadius? _defaultBorderRadius;
  final BoxFit fit;
  final VoidCallback? onTap;
  final String? heroTag; // لتفعيل Hero animation
  final String? semanticsLabel;
  final Widget? errorWidget; // custom error widget
  final Widget? loadingWidget; // custom loading widget

  // ───────────────────────────────────────────────────────────────
  // CONSTRUCTORS
  // ───────────────────────────────────────────────────────────────

  /// صورة من assets
  const AppImage.asset(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.shape = AppImageShape.rectangle,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.onTap,
    this.heroTag,
    this.semanticsLabel,
    this.errorWidget,
    this.loadingWidget,
  }) : _defaultWidth = null,
       _defaultHeight = null,
       _defaultBorderRadius = AppRadius.lg,
       memoryBytes = null,
       isNetwork = false;

  /// صورة من network
  const AppImage.network(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.shape = AppImageShape.rectangle,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.onTap,
    this.heroTag,
    this.semanticsLabel,
    this.errorWidget,
    this.loadingWidget,
  }) : _defaultWidth = null,
       _defaultHeight = null,
       _defaultBorderRadius = AppRadius.lg,
       memoryBytes = null,
       isNetwork = true;

  /// avatar دائري — shortcut شائع
  const AppImage.avatar(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.onTap,
    this.heroTag,
    this.semanticsLabel,
    this.errorWidget,
    this.loadingWidget,
    this.isNetwork = true,
  }) : _defaultWidth = AppComponentSize.large,
       _defaultHeight = AppComponentSize.large,
       _defaultBorderRadius = AppRadius.none,
       memoryBytes = null,
       shape = AppImageShape.circle,
       borderRadius = null;

  /// banner عرض كامل
  const AppImage.banner(
    this.path, {
    super.key,
    this.height,
    this.width = double.infinity,
    this.fit = BoxFit.cover,
    this.onTap,
    this.heroTag,
    this.semanticsLabel,
    this.errorWidget,
    this.loadingWidget,
    this.isNetwork = true,
  }) : _defaultWidth = null,
       _defaultHeight = AppComponentSize.cardHeight,
       _defaultBorderRadius = AppRadius.xl,
       memoryBytes = null,
       shape = AppImageShape.rounded,
       borderRadius = null;

  /// صورة مربعة (Square)
  const AppImage.square(
    this.path, {
    super.key,
    required double size,
    this.shape = AppImageShape.rectangle,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.onTap,
    this.heroTag,
    this.semanticsLabel,
    this.errorWidget,
    this.loadingWidget,
    this.isNetwork = true,
  }) : width = size,
       height = size,
       _defaultWidth = null,
       _defaultHeight = null,
       _defaultBorderRadius = AppRadius.lg,
       memoryBytes = null;

  /// Image bytes held temporarily before they are uploaded.
  const AppImage.memory(
    Uint8List bytes, {
    super.key,
    this.width,
    this.height,
    this.shape = AppImageShape.rectangle,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.onTap,
    this.heroTag,
    this.semanticsLabel,
    this.errorWidget,
    this.loadingWidget,
  }) : path = '',
       memoryBytes = bytes,
       _defaultWidth = null,
       _defaultHeight = null,
       _defaultBorderRadius = AppRadius.lg,
       isNetwork = false;

  // ───────────────────────────────────────────────────────────────
  // BUILD
  // ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final w = width ?? _defaultWidth?.of(context);
    final h = height ?? _defaultHeight?.of(context);
    final radius =
        borderRadius ??
        _defaultBorderRadius?.of(context) ??
        AppRadius.lg.of(context);

    if (w == null && h == null) {
      // إذا كان العرض والارتفاع null، نستخدم SizedBox.expand
      // أو نترك الصورة تأخذ حجمها الطبيعي
    }

    Widget image = _buildImage(context, w, h);

    // ── تطبيق الشكل (clip)
    image = _applyShape(image, w, h, radius);

    // ── Semantics
    if (semanticsLabel != null) {
      image = Semantics(label: semanticsLabel, image: true, child: image);
    }

    // ── Hero animation
    if (heroTag != null) {
      image = Hero(tag: heroTag!, child: image);
    }

    // ── onTap
    if (onTap != null) {
      image = GestureDetector(onTap: onTap, child: image);
    }

    return image;
  }

  // ───────────────────────────────────────────────────────────────
  // BUILD IMAGE
  // ───────────────────────────────────────────────────────────────

  Widget _buildImage(BuildContext context, double? w, double? h) {
    final bytes = memoryBytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        width: w == double.infinity ? null : w,
        height: h,
        fit: fit,
        errorBuilder: (context, _, _) => _buildError(context, w, h),
      );
    }
    if (!isNetwork) {
      return Image.asset(
        path,
        width: w == double.infinity ? null : w,
        height: h,
        fit: fit,
        errorBuilder: (context, _, _) => _buildError(context, w, h),
      );
    }

    return Image.network(
      path,
      width: w == double.infinity ? null : w,
      height: h,
      fit: fit,
      loadingBuilder: (_, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return loadingWidget ?? _buildShimmer(context, w, h);
      },
      errorBuilder: (context, _, _) =>
          errorWidget ?? _buildError(context, w, h),
    );
  }

  // ───────────────────────────────────────────────────────────────
  // SHAPE CLIPPING
  // ───────────────────────────────────────────────────────────────

  Widget _applyShape(Widget child, double? w, double? h, double radius) =>
      switch (shape) {
        AppImageShape.rectangle => SizedBox(
          width: w == double.infinity ? null : w,
          height: h,
          child: child,
        ),

        AppImageShape.rounded => ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: SizedBox(
            width: w == double.infinity ? null : w,
            height: h,
            child: child,
          ),
        ),

        AppImageShape.circle => ClipOval(
          child: SizedBox(width: w, height: h, child: child),
        ),
      };

  // ───────────────────────────────────────────────────────────────
  // PLACEHOLDER / ERROR
  // ───────────────────────────────────────────────────────────────

  /// Shimmer بسيط للـ loading
  Widget _buildShimmer(BuildContext context, double? w, double? h) {
    final width = w;
    final height = h ?? AppComponentSize.imagePlaceholderHeight.of(context);
    final borderRadiusValue = shape == AppImageShape.circle
        ? (width ?? height) / 2
        : shape == AppImageShape.rounded
        ? (borderRadius ??
              _defaultBorderRadius?.of(context) ??
              AppRadius.lg.of(context))
        : AppRadius.none.of(context);

    return _ShimmerBox(
      width: width == double.infinity ? null : width,
      height: height,
      borderRadius: borderRadiusValue,
    );
  }

  /// Error fallback
  Widget _buildError(BuildContext context, double? w, double? h) {
    final width = w;
    final height = h ?? AppComponentSize.imagePlaceholderHeight.of(context);
    final iconSize = (width ?? height) * 0.4;

    return Container(
      width: width == double.infinity ? null : width,
      height: height,
      color: context.ui.theme.colors.surfaceContainerHighest,
      child: AppIcon.fixed(
        AppIcons.brokenImage,
        pixelSize: iconSize.clamp(
          AppIconSize.imageFallbackMin.of(context),
          AppIconSize.imageFallbackMax.of(context),
        ),
        color: context.ui.theme.colors.onSurfaceVariant,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// _ShimmerBox — shimmer animation بدون package خارجي
// ─────────────────────────────────────────────────────────────────

class _ShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const _ShimmerBox({
    this.width,
    required this.height,
    required this.borderRadius,
  });

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(
      begin: -1,
      end: 2,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ui.theme.colors;
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            stops: [
              (_animation.value - 0.3).clamp(0.0, 1.0),
              _animation.value.clamp(0.0, 1.0),
              (_animation.value + 0.3).clamp(0.0, 1.0),
            ],
            colors: [
              colors.surfaceContainerLow,
              colors.surfaceContainerHighest,
              colors.surfaceContainerLow,
            ],
          ),
        ),
      ),
    );
  }
}
