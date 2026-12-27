part of '../app_enums.dart';

// ═══════════════════════════════════════════════════════════════════
// COMPONENT SIZE TOKENS
// ═══════════════════════════════════════════════════════════════════

/// 🎯 Component dimension tokens for consistent sizing
///
/// Provides standard sizes for common UI components, ensuring
/// consistent touch targets and visual proportions across screen sizes.
///
/// Example:
/// ```dart
/// SizedBox(
///   height: AppComponentSize.medium.of(context),
///   child: ElevatedButton(...),
/// )
/// ```
class AppComponentSize extends ResponsiveToken {
  const AppComponentSize(super.mobile, super.tablet, super.desktop);

  // ─── Predefined tokens ───────────────────────────────────────────

  /// No size — zero dimension
  /// Mobile: 0px | Tablet: 0px | Desktop: 0px
  static const none = AppComponentSize(0, 0, 0);

  /// Tiny component — small badges, indicators
  /// Mobile: 32px | Tablet: 36px | Desktop: 40px
  static const tiny = AppComponentSize(32, 36, 40);

  /// Small component — compact buttons, chips
  /// Mobile: 36px | Tablet: 40px | Desktop: 44px
  static const small = AppComponentSize(36, 40, 44);

  /// Medium component — standard buttons, inputs
  /// Mobile: 40px | Tablet: 44px | Desktop: 48px
  static const medium = AppComponentSize(40, 44, 48);

  /// Large component — prominent buttons, tall inputs
  /// Mobile: 48px | Tablet: 52px | Desktop: 56px
  static const large = AppComponentSize(48, 52, 56);

  /// Extra large component — hero buttons, featured elements
  /// Mobile: 56px | Tablet: 60px | Desktop: 64px
  static const xLarge = AppComponentSize(56, 60, 64);

  /// Fixed cashier basket pane and centered opening form.
  static const posBasketWidth = AppComponentSize(420, 420, 420);
  static const posShiftWidth = AppComponentSize(560, 560, 560);
  static const posRow = AppComponentSize(48, 48, 48);

  /// Cashier settlement touch target; never below 64 dp.
  static const posPay = AppComponentSize(64, 64, 64);

  /// Collapsed desktop navigation sidebar.
  /// Mobile: 72px | Tablet: 80px | Desktop: 88px
  static const sidebarCollapsed = AppComponentSize(72, 80, 88);

  /// Card width — standard card container width
  /// Mobile: 280px | Tablet: 320px | Desktop: 360px
  static const cardWidth = AppComponentSize(280, 320, 360);
  static const dashboardMobileCardWidth = AppComponentSize(400, 400, 400);

  /// Card height — standard card container height
  /// Mobile: 200px | Tablet: 240px | Desktop: 280px
  static const cardHeight = AppComponentSize(200, 240, 280);

  /// Maximum width for responsive create/edit form dialogs.
  /// Mobile: 480px | Tablet: 600px | Desktop: 720px
  static const formDialogWidth = AppComponentSize(480, 600, 720);

  static const transactionDialogWidth = AppComponentSize(480, 720, 960);

  /// Content caps for full-page forms, settings and details.
  static const formContentWidth = AppComponentSize(720, 720, 720);
  static const settingsContentWidth = AppComponentSize(840, 840, 840);
  static const detailContentWidth = AppComponentSize(1100, 1100, 1100);

  /// Semantic form field widths. Resolve without scaling and clamp to pane.
  static const fieldExtraSmallWidth = AppComponentSize(96, 96, 96);
  static const fieldSmallWidth = AppComponentSize(160, 160, 160);
  static const fieldMediumWidth = AppComponentSize(280, 280, 280);

  /// Minimum horizontal target for form footer actions.
  static const formActionMinWidth = AppComponentSize(96, 96, 96);

  /// Bound long button text even when the parent offers a wide row.
  static const buttonLabelMaxWidth = AppComponentSize(280, 280, 280);

  /// Search field maximum width in list toolbars (full width on phones).
  /// Mobile: 320px | Tablet: 360px | Desktop: 420px
  static const searchFieldWidth = AppComponentSize(320, 360, 420);

  /// Filter control and desktop sort panel width in list toolbars.
  /// Mobile: 200px | Tablet: 260px | Desktop: 260px
  static const filterControlWidth = AppComponentSize(200, 260, 260);

  /// Compact width for numeric selectors such as rows per page.
  static const pageSizeControlWidth = AppComponentSize(88, 96, 104);

  /// Minimum width for the inline details panel.
  /// Mobile: 360px | Tablet: 360px | Desktop: 360px
  static const chipHeight = AppComponentSize(28, 28, 28);
  static const salesUnitsPanelWidth = AppComponentSize(420, 420, 420);
  static const workPanelCompact = AppComponentSize(280, 280, 320);
  static const workPanelNormal = AppComponentSize(360, 360, 420);
  static const workPanelWide = AppComponentSize(420, 420, 600);
  static const workPanelMinContent = AppComponentSize(280, 280, 320);
  static const workPanelMaxHeight = AppComponentSize(720, 780, 780);
  static const workPanelResizeHandle = AppComponentSize(16, 16, 16);
  static const workPanelTabletFraction = 0.4;
  static const detailsPanelWidth = AppComponentSize(360, 360, 360);

  /// Minimum width used when sizing search fields and statistics cards.
  /// Mobile: 180px | Tablet: 180px | Desktop: 180px
  static const compactContentMinWidth = AppComponentSize(180, 180, 180);

  /// Fallback height for images without an explicit height.
  /// Mobile: 100px | Tablet: 100px | Desktop: 100px
  static const imagePlaceholderHeight = AppComponentSize(100, 100, 100);

  /// Avatar — standard profile picture size
  /// Mobile: 40px | Tablet: 48px | Desktop: 56px
  static const avatar = AppComponentSize(40, 48, 56);

  /// Small avatar — compact avatar (list items)
  /// Mobile: 32px | Tablet: 36px | Desktop: 40px
  static const avatarSmall = AppComponentSize(32, 36, 40);

  /// Large avatar — prominent profile picture (profile screen)
  /// Mobile: 64px | Tablet: 72px | Desktop: 80px
  static const avatarLarge = AppComponentSize(64, 72, 80);

  /// Minimum height of a clickable image upload/drop zone.
  /// Mobile: 144px | Tablet: 160px | Desktop: 176px
  static const imageDropZoneMinHeight = AppComponentSize(144, 160, 176);

  /// Large logo preview for feature grid tiles.
  /// Mobile: 72px | Tablet: 80px | Desktop: 88px
  static const logoPreview = AppComponentSize(72, 80, 88);

  /// Minimum width of a secondary table column before it is hidden.
  /// Mobile: 96px | Tablet: 112px | Desktop: 120px
  static const tableColumnMin = AppComponentSize(96, 112, 120);

  /// Minimum width of the primary table column (never hidden).
  /// Mobile: 160px | Tablet: 200px | Desktop: 220px
  static const tableColumnPrimaryMin = AppComponentSize(160, 200, 220);

  /// Fixed width of a floating toast on tablet/desktop (a phone uses the
  /// available screen width). Kept within the requested 360–420px range.
  /// Mobile: 360px | Tablet: 400px | Desktop: 420px
  static const toastWidth = AppComponentSize(360, 400, 420);

  /// @deprecated Use [toastWidth].
  @Deprecated('Use toastWidth.')
  static const snackBarWidth = toastWidth;

  /// Grid tile (data grid view) maximum width and fixed height.
  /// Width mobile: 160px | Tablet: 200px | Desktop: 220px
  static const gridTileWidth = AppComponentSize(160, 200, 220);

  /// Grid tile height.
  /// Mobile: 176px | Tablet: 192px | Desktop: 208px
  static const gridTileHeight = AppComponentSize(208, 224, 240);

  /// Hit area — minimum touch target size (accessibility)
  /// Mobile: 44px | Tablet: 48px | Desktop: 52px
  static const hitArea = AppComponentSize(44, 48, 52);

  /// Width of one value cell in the matrix editor grid.
  /// Mobile: 104px | Tablet: 112px | Desktop: 120px
  static const matrixCellWidth = AppComponentSize(104, 112, 120);

  /// Width of the sticky row-header column in the matrix editor grid.
  /// Mobile: 120px | Tablet: 136px | Desktop: 152px
  static const matrixHeaderWidth = AppComponentSize(120, 136, 152);

  /// Height of one matrix editor row (header and cells share it).
  /// Mobile: 60px | Tablet: 64px | Desktop: 68px
  static const matrixRowHeight = AppComponentSize(60, 64, 68);

  /// Full size — takes all available space
  /// Use with caution in [SizedBox] as it will try to expand infinitely
  static const full = AppComponentSize(
    double.infinity,
    double.infinity,
    double.infinity,
  );

  @override
  AppComponentSize overrideWith({
    double? mobile,
    double? tablet,
    double? desktop,
  }) {
    return AppComponentSize(
      mobile ?? this.mobile,
      tablet ?? this.tablet,
      desktop ?? this.desktop,
    );
  }

  /// Creates a [SizedBox] with this size
  ///
  /// Convenient for creating empty spaces or fixed-size containers
  ///
  /// Parameters:
  /// - [isWidth]: If true, creates width SizedBox, otherwise height
  ///
  /// Example:
  /// ```dart
  /// // Vertical spacing
  /// AppComponentSize.medium.sizedBox(context)
  ///
  /// // Horizontal spacing
  /// AppComponentSize.medium.sizedBox(context, isWidth: true)
  /// ```
  SizedBox sizedBox(BuildContext context, {bool isWidth = false}) {
    final value = of(context);
    return isWidth ? SizedBox(width: value) : SizedBox(height: value);
  }

  /// Creates [BoxConstraints] with this size as minimum
  ///
  /// Useful for constraining widgets to a minimum size
  ///
  /// Parameters:
  /// - [isWidth]: If true, sets minWidth, otherwise minHeight
  ///
  /// Example:
  /// ```dart
  /// ConstrainedBox(
  ///   constraints: AppComponentSize.hitArea.constraints(context),
  ///   child: IconButton(...),
  /// )
  /// ```
  BoxConstraints constraints(BuildContext context, {bool isWidth = true}) {
    final value = of(context);
    return isWidth
        ? BoxConstraints(minWidth: value)
        : BoxConstraints(minHeight: value);
  }
}

