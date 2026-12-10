import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/foundation/utils/logger.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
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
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create_permissions.dart';

typedef QuickCreateDialogHandler =
    Future<int?> Function(BuildContext context, String? initialName);
typedef QuickCreateCanLaunch = bool Function(QuickCreateKind kind);

/// Application composition adapter for the Core quick-create contract.
///
/// Feature handlers keep validation and persistence in their owning feature;
/// each handler presents its existing Core AppFormDialog editor and returns
/// the persisted entity ID directly from the successful save effect.
class AppQuickCreateLauncher implements QuickCreateLauncher {
  AppQuickCreateLauncher({
    required this.contextProvider,
    Map<QuickCreateKind, QuickCreateDialogHandler>? handlers,
    QuickCreateCanLaunch? canLaunch,
    FlashMessages? flashMessages,
  }) : _flashMessages = flashMessages ??
           (sl.isRegistered<FlashMessages>() ? sl<FlashMessages>() : null),
       _handlers = handlers ?? _defaultHandlers,
       _canLaunch = canLaunch ?? QuickCreatePermissions.canQuickCreate;

  final BuildContext? Function() contextProvider;
  final Map<QuickCreateKind, QuickCreateDialogHandler> _handlers;
  final QuickCreateCanLaunch _canLaunch;
  final FlashMessages? _flashMessages;

  void _reportFailure(BuildContext context, Object error, StackTrace stackTrace) {
    Logger.error('Quick create editor failed', error: error, stackTrace: stackTrace);
    final failure = switch (error) {
      Failure value => value,
      AppException value => ExceptionMapper.map(value),
      _ => UnexpectedFailure(messageKey: ErrorKeys.unexpected),
    };
    final messages = _flashMessages;
    if (messages != null) {
      messages.post(failure.messageKey, MessageType.error);
    } else if (context.mounted) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: failure.messageKey,
        type: MessageType.error,
      );
    }
  }

  static final Map<QuickCreateKind, QuickCreateDialogHandler> _defaultHandlers =
      {
        QuickCreateKind.productType: (context, initialName) =>
            showProductTypeEditor(context, initialName: initialName),
        QuickCreateKind.brand: (context, initialName) =>
            showBrandEditor(context, initialName: initialName),
        QuickCreateKind.category: (context, initialName) =>
            showCategoryEditor(context, initialName: initialName),
        QuickCreateKind.color: (context, initialName) =>
            showColorEditor(context, initialName: initialName),
        QuickCreateKind.country: (context, initialName) =>
            showCountryEditor(context, initialName: initialName),
        QuickCreateKind.gender: (context, initialName) =>
            showGenderEditor(context, initialName: initialName),
        QuickCreateKind.unit: (context, initialName) =>
            showUnitEditor(context, initialName: initialName),
        QuickCreateKind.ageGroup: (context, initialName) =>
            showAgeGroupEditor(context, initialName: initialName),
        QuickCreateKind.season: (context, initialName) =>
            showSeasonEditor(context, initialName: initialName),
        QuickCreateKind.collection: (context, initialName) =>
            showCollectionEditor(context, initialName: initialName),
        QuickCreateKind.sport: (context, initialName) =>
            showSportEditor(context, initialName: initialName),
        QuickCreateKind.tag: (context, initialName) =>
            showTagEditor(context, initialName: initialName),
        QuickCreateKind.material: (context, initialName) =>
            showMaterialEditor(context, initialName: initialName),
        QuickCreateKind.fabricType: (context, initialName) =>
            showFabricTypeEditor(context, initialName: initialName),
        QuickCreateKind.careInstruction: (context, initialName) =>
            showCareInstructionEditor(context, initialName: initialName),
      };

  static bool hasDefaultHandlerFor(QuickCreateKind kind) =>
      _defaultHandlers.containsKey(kind);

  @override
  Future<int?> launch(QuickCreateKind kind, {String? initialName}) async {
    if (!_canLaunch(kind)) return null;
    final context = contextProvider();
    final handler = _handlers[kind];
    if (context == null || !context.mounted) return null;
    if (handler == null) {
      _reportFailure(context, StateError('No quick-create handler for $kind'), StackTrace.current);
      return null;
    }
    try {
      final id = await handler(context, initialName);
      return id != null && id > 0 ? id : null;
    } catch (error, stackTrace) {
      _reportFailure(context, error, stackTrace);
      return null;
    }
  }
}
