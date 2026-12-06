import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/dialogs/age_group_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/dialogs/brand_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/dialogs/care_instruction_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/dialogs/category_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/dialogs/collections_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/dialogs/color_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/dialogs/country_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/dialogs/fabric_types_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/genders/presentation/dialogs/gender_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/materials/presentation/dialogs/materials_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/dialogs/product_type_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/dialogs/seasons_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/sports/presentation/dialogs/sport_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/tags/presentation/dialogs/tag_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/dialogs/unit_editor_launcher.dart';

typedef QuickCreateDialogHandler = Future<int?> Function(BuildContext context);

/// Application composition adapter for the Core quick-create contract.
///
/// Feature handlers keep validation and persistence in their owning feature;
/// each handler presents its existing Core AppFormDialog editor and returns
/// the persisted entity ID directly from the successful save effect.
class AppQuickCreateLauncher implements QuickCreateLauncher {
  AppQuickCreateLauncher({
    required this.contextProvider,
    Map<QuickCreateKind, QuickCreateDialogHandler>? handlers,
  }) : _handlers = handlers ?? _defaultHandlers;

  final BuildContext? Function() contextProvider;
  final Map<QuickCreateKind, QuickCreateDialogHandler> _handlers;

  static final Map<QuickCreateKind, QuickCreateDialogHandler> _defaultHandlers =
      {
        QuickCreateKind.productType: (context) =>
            showProductTypeEditor(context),
        QuickCreateKind.brand: (context) => showBrandEditor(context),
        QuickCreateKind.category: (context) => showCategoryEditor(context),
        QuickCreateKind.color: (context) => showColorEditor(context),
        QuickCreateKind.country: (context) => showCountryEditor(context),
        QuickCreateKind.gender: (context) => showGenderEditor(context),
        QuickCreateKind.unit: (context) => showUnitEditor(context),
        QuickCreateKind.ageGroup: (context) => showAgeGroupEditor(context),
        QuickCreateKind.season: (context) => showSeasonEditor(context),
        QuickCreateKind.collection: (context) => showCollectionEditor(context),
        QuickCreateKind.sport: (context) => showSportEditor(context),
        QuickCreateKind.tag: (context) => showTagEditor(context),
        QuickCreateKind.material: (context) => showMaterialEditor(context),
        QuickCreateKind.fabricType: (context) => showFabricTypeEditor(context),
        QuickCreateKind.careInstruction: (context) =>
            showCareInstructionEditor(context),
      };

  static bool hasDefaultHandlerFor(QuickCreateKind kind) =>
      _defaultHandlers.containsKey(kind);

  @override
  Future<int?> launch(QuickCreateKind kind) async {
    final context = contextProvider();
    final handler = _handlers[kind];
    if (context == null || !context.mounted || handler == null) return null;
    try {
      final id = await handler(context);
      return id != null && id > 0 ? id : null;
    } catch (_) {
      return null;
    }
  }
}
