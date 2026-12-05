import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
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

typedef QuickCreateDialogHandler = Future<bool?> Function(BuildContext context);

/// Application composition adapter for the Core quick-create contract.
///
/// Feature handlers keep validation and persistence in their owning feature;
/// each handler presents its existing Core AppFormDialog editor. The created
/// lookup ID is resolved from the before/after lookup snapshots, so no feature
/// form or repository is imported by Core.
class AppQuickCreateLauncher implements QuickCreateLauncher {
  AppQuickCreateLauncher({
    required this.contextProvider,
    required GetCatalogLookupUseCase getLookup,
    Map<QuickCreateKind, QuickCreateDialogHandler>? handlers,
  }) : _getLookup = getLookup,
       _handlers = handlers ?? _defaultHandlers;

  final BuildContext? Function() contextProvider;
  final GetCatalogLookupUseCase _getLookup;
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

  @override
  Future<int?> launch(QuickCreateKind kind) async {
    final context = contextProvider();
    final handler = _handlers[kind];
    if (context == null || !context.mounted || handler == null) return null;

    final lookupKind = _lookupKind(kind);
    try {
      final beforeResult = await _getLookup(lookupKind);
      final beforeIds = beforeResult.fold<Set<int>?>(
        (_) => null,
        (items) => items.map((item) => item.id).toSet(),
      );
      if (beforeIds == null || !context.mounted) return null;

      final saved = await handler(context);
      if (saved != true || !context.mounted) return null;

      final afterResult = await _getLookup(lookupKind);
      return afterResult.fold<int?>((_) => null, (items) {
        final addedIds = items
            .map((item) => item.id)
            .where((id) => !beforeIds.contains(id))
            .toSet();
        // Fail closed if a concurrent create makes the new row ambiguous.
        return addedIds.length == 1 ? addedIds.single : null;
      });
    } catch (_) {
      return null;
    }
  }

  CatalogLookupKind _lookupKind(QuickCreateKind kind) => switch (kind) {
    QuickCreateKind.productType => CatalogLookupKind.productTypes,
    QuickCreateKind.brand => CatalogLookupKind.brands,
    QuickCreateKind.category => CatalogLookupKind.categories,
    QuickCreateKind.color => CatalogLookupKind.colors,
    QuickCreateKind.country => CatalogLookupKind.countries,
    QuickCreateKind.gender => CatalogLookupKind.genders,
    QuickCreateKind.unit => CatalogLookupKind.units,
    QuickCreateKind.ageGroup => CatalogLookupKind.ageGroups,
    QuickCreateKind.season => CatalogLookupKind.seasons,
    QuickCreateKind.collection => CatalogLookupKind.collections,
    QuickCreateKind.sport => CatalogLookupKind.sports,
    QuickCreateKind.tag => CatalogLookupKind.tags,
    QuickCreateKind.material => CatalogLookupKind.materials,
    QuickCreateKind.fabricType => CatalogLookupKind.fabricTypes,
    QuickCreateKind.careInstruction => CatalogLookupKind.careInstructions,
  };
}
