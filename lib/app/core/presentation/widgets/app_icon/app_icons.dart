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
  static const moveSortDown = AppIconData.material(Icons.keyboard_arrow_down);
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
  static const camera = AppIconData.material(Icons.photo_camera_outlined);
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

  // Navigation entries: one meaning per icon (see `shell/destinations.dart`).
  static const posRegister = AppIconData.material(Icons.point_of_sale_outlined);
  static const cashierCheckout = AppIconData.material(
    Icons.shopping_basket_outlined,
  );
  static const shiftHistory = AppIconData.material(Icons.history);
  static const purchaseReturns = AppIconData.material(
    Icons.assignment_return_outlined,
  );
  static const damagedStock = AppIconData.material(
    Icons.report_problem_outlined,
  );
  static const productsPricing = AppIconData.material(Icons.sell_outlined);
  static const accounting = AppIconData.material(Icons.menu_book_outlined);
  static const settings = AppIconData.material(Icons.settings_outlined);
  static const salesInvoices = AppIconData.material(Icons.receipt_outlined);
  static const purchaseInvoices = AppIconData.material(
    Icons.description_outlined,
  );
  static const suppliers = AppIconData.material(Icons.local_shipping_outlined);
  static const masterData = AppIconData.material(Icons.dataset_outlined);
  static const priceLists = AppIconData.material(Icons.price_change_outlined);
  static const priceRules = AppIconData.material(Icons.rule_outlined);
  static const priceAlerts = AppIconData.material(
    Icons.notification_important_outlined,
  );
  static const costs = AppIconData.material(Icons.calculate_outlined);
  static const stockBalances = AppIconData.material(Icons.inventory_outlined);
  static const moneyTransfers = AppIconData.material(Icons.sync_alt);
  static const stockTransfers = AppIconData.material(Icons.swap_horiz);
  static const stockCounts = AppIconData.material(Icons.fact_check_outlined);
  static const reorderLevels = AppIconData.material(
    Icons.production_quantity_limits_outlined,
  );
  static const financialAccounts = AppIconData.material(Icons.wallet_outlined);
  static const cashboxes = AppIconData.material(Icons.savings_outlined);
  static const banks = AppIconData.material(Icons.account_balance_outlined);
  static const currencies = AppIconData.material(
    Icons.monetization_on_outlined,
  );
  static const exchangeRates = AppIconData.material(Icons.currency_exchange);
  static const expenses = AppIconData.material(Icons.money_off_outlined);
  static const expenseReview = AppIconData.material(Icons.rate_review_outlined);
  static const payroll = AppIconData.material(Icons.paid_outlined);
  static const deferredExpenses = AppIconData.material(Icons.schedule_outlined);
  static const reasons = AppIconData.material(Icons.topic_outlined);
  static const partyBalances = AppIconData.material(Icons.balance_outlined);
  static const balanceAdjustments = AppIconData.material(
    Icons.exposure_outlined,
  );
  static const chartOfAccounts = AppIconData.material(Icons.lan_outlined);
  static const accountMapping = AppIconData.material(Icons.link_outlined);
  static const journal = AppIconData.material(Icons.auto_stories_outlined);
  static const periods = AppIconData.material(Icons.event_available_outlined);
  static const revaluation = AppIconData.material(Icons.published_with_changes);
  static const branches = AppIconData.material(Icons.store_outlined);
  static const posTerminals = AppIconData.material(Icons.devices_outlined);
  static const employees = AppIconData.material(Icons.badge_outlined);
  static const userAccounts = AppIconData.material(
    Icons.manage_accounts_outlined,
  );
  static const systemSettings = AppIconData.material(
    Icons.display_settings_outlined,
  );
  static const printTemplates = AppIconData.material(
    Icons.design_services_outlined,
  );
  static const printer = AppIconData.material(Icons.print_outlined);

  /// Placeholder until a brand SVG asset (`AppIconData.svg(...)`) is added.
  static const google = AppIconData.material(Icons.account_circle_outlined);
}
