import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon_data.dart';

/// The single place where the app's icons are defined.
///
/// Add an icon here, then use it as `AppIcon(AppIcons.email)`. To change an
/// icon everywhere (e.g. Material → SVG) edit only its line below.
abstract final class AppIcons {
  static const email = AppIconData.material(Icons.mail_outline);
  static const lock = AppIconData.material(Icons.lock_outline);
  static const visibility = AppIconData.material(Icons.visibility_outlined);
  static const visibilityOff = AppIconData.material(
    Icons.visibility_off_outlined,
  );
  static const person = AppIconData.material(Icons.person_outline);
  static const phone = AppIconData.material(Icons.phone_outlined);
  static const pin = AppIconData.material(Icons.pin_outlined);
  static const logout = AppIconData.material(Icons.logout_outlined);

  static const brands = AppIconData.material(Icons.workspace_premium_outlined);
  static const colors = AppIconData.material(Icons.palette_outlined);
  static const catalog = AppIconData.material(Icons.category_outlined);
  static const categories = AppIconData.material(Icons.account_tree_outlined);
  static const products = AppIconData.material(Icons.shopping_bag_outlined);
  static const warehouses = AppIconData.material(Icons.warehouse_outlined);
  static const productTypes = AppIconData.material(Icons.inventory_2_outlined);
  static const units = AppIconData.material(Icons.straighten_outlined);
  static const optionSets = AppIconData.material(Icons.list_alt_outlined);
  static const attributes = AppIconData.material(Icons.tune_outlined);
  static const materials = AppIconData.material(Icons.layers_outlined);
  static const fabricTypes = AppIconData.material(Icons.texture);
  static const genders = AppIconData.material(Icons.wc_outlined);
  static const ageGroups = AppIconData.material(Icons.child_care_outlined);
  static const sports = AppIconData.material(Icons.sports_soccer_outlined);
  static const tags = AppIconData.material(Icons.label_outline);
  static const sizeSystems = AppIconData.material(Icons.square_foot_outlined);
  static const careInstructions = AppIconData.material(
    Icons.local_laundry_service_outlined,
  );
  static const seasons = AppIconData.material(Icons.wb_sunny_outlined);
  static const collections = AppIconData.material(
    Icons.collections_bookmark_outlined,
  );
  static const countries = AppIconData.material(Icons.public_outlined);
  static const add = AppIconData.material(Icons.add_outlined);
  static const remove = AppIconData.material(Icons.remove);
  static const star = AppIconData.material(Icons.star);
  static const starOutline = AppIconData.material(Icons.star_border);

  static const sale = AppIconData.material(Icons.receipt_long_outlined);
  static const purchase = AppIconData.material(Icons.shopping_cart_outlined);
  static const payment = AppIconData.material(Icons.payments_outlined);
  static const customers = AppIconData.material(Icons.groups_outlined);
  static const reports = AppIconData.material(Icons.bar_chart_outlined);
  static const cash = AppIconData.material(
    Icons.account_balance_wallet_outlined,
  );
  static const receivable = AppIconData.material(Icons.south_west);
  static const payable = AppIconData.material(Icons.north_east);
  static const trendUp = AppIconData.material(Icons.trending_up);
  static const info = AppIconData.material(Icons.info_outline);
  static const refresh = AppIconData.material(Icons.refresh);

  /// Fallback drawn when an image fails to load.
  static const brokenImage = AppIconData.material(Icons.broken_image_outlined);

  static const home = AppIconData.material(Icons.home_outlined);
  static const homeActive = AppIconData.material(Icons.home);
  static const profile = AppIconData.material(Icons.person_outline);
  static const profileActive = AppIconData.material(Icons.person);

  // Message kinds (InlineBanner, MessageViewWidgets). `info` is above.
  static const success = AppIconData.material(Icons.check_circle_outline);
  static const error = AppIconData.material(Icons.error_outline);
  static const warning = AppIconData.material(Icons.warning_amber_outlined);
  static const close = AppIconData.material(Icons.close_outlined);
  static const copy = AppIconData.material(Icons.content_copy_outlined);
  static const notifications = AppIconData.material(
    Icons.notifications_outlined,
  );
  static const more = AppIconData.material(Icons.more_vert);
  static const back = AppIconData.material(Icons.arrow_back);
  static const sidebarCollapse = AppIconData.material(Icons.menu_open);
  static const sidebarExpand = AppIconData.material(Icons.menu);
  static const railLabels = AppIconData.material(Icons.short_text);
  static const menu = AppIconData.material(Icons.menu);

  // Pickers (ScopeSelector).
  static const expand = AppIconData.material(Icons.expand_more);
  static const calendar = AppIconData.material(Icons.calendar_today_outlined);
  static const search = AppIconData.material(Icons.search);
  static const sortNeutral = AppIconData.material(Icons.unfold_more);
  static const sortAscending = AppIconData.material(Icons.arrow_upward);
  static const sortDescending = AppIconData.material(Icons.arrow_downward);
  static const moveSortUp = AppIconData.material(Icons.keyboard_arrow_up);
  static const check = AppIconData.material(Icons.check_outlined);
  static const checklist = AppIconData.material(Icons.checklist);

  // Row / record actions.
  static const edit = AppIconData.material(Icons.edit_outlined);
  static const delete = AppIconData.material(Icons.delete_outline);
  static const backspace = AppIconData.material(Icons.backspace_outlined);
  static const deleteSweep = AppIconData.material(Icons.delete_sweep_outlined);
  static const restartAlt = AppIconData.material(Icons.restart_alt);
  static const undo = AppIconData.material(Icons.undo);
  static const redo = AppIconData.material(Icons.redo);
  static const paste = AppIconData.material(Icons.content_paste_outlined);
  static const scan = AppIconData.material(Icons.qr_code_scanner);
  static const cardView = AppIconData.material(Icons.view_agenda_outlined);
  static const sort = AppIconData.material(Icons.swap_vert);
  static const filter = AppIconData.material(Icons.filter_alt_outlined);
  static const collapse = AppIconData.material(Icons.expand_less);
  static const chevronEnd = AppIconData.material(Icons.chevron_right);
  static const chevronStart = AppIconData.material(Icons.chevron_left);
  static const gridView = AppIconData.material(Icons.grid_view);
  static const tableView = AppIconData.material(Icons.table_rows_outlined);
  static const block = AppIconData.material(Icons.pause_circle_outline);
  static const restore = AppIconData.material(Icons.toggle_on);
  static const upload = AppIconData.material(Icons.upload_outlined);
  static const image = AppIconData.material(Icons.image_outlined);

  /// Placeholder until a brand SVG asset (`AppIconData.svg(...)`) is added.
  static const google = AppIconData.material(Icons.account_circle_outlined);
}
