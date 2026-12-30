import 'dart:io';

import 'crud_exceptions.dart';

final engineConstruction = RegExp(r'\bCrudListScreen\s*(?:<[^>]+>)?\s*\(');
final directListConstruction = RegExp(
  r'\b(?:ListPageTemplate|AppDataView|AppDataTable|DataTable)'
  r'\s*(?:<[^>]+>)?\s*\(',
);
final screenName = RegExp(r'_(?:screen|page)\.dart$');
final _directDialog = RegExp(r'\bAppFormDialog\s*(?:<[^>]+>)?\s*\(');
Map<String, String> readFeatureSources() => {
  for (final file in Directory(
    'lib/app/features',
  ).listSync(recursive: true).whereType<File>())
    if (file.path.endsWith('.dart') &&
        !file.path.endsWith('.g.dart') &&
        !file.path.endsWith('.freezed.dart'))
      file.path.replaceAll('\\', '/'): file.readAsStringSync(),
};

bool isPresentation(String path) => path.contains('/presentation/');

bool hasManualList(String path, String source) {
  if (!screenName.hasMatch(path)) return false;
  // Stable signals for existing load-more, query callbacks and pagination.
  // A wizard's PageView.onPageChanged alone is not a CRUD list.
  return RegExp(r'\bonLoadMore\s*:').hasMatch(source) ||
      (RegExp(r'\bonSearch\s*:').hasMatch(source) &&
          RegExp(r'\bonQuery\s*:').hasMatch(source)) ||
      (RegExp(r'\bonPageChanged\s*:').hasMatch(source) &&
          RegExp(r'\b(?:pageSize|totalCount)\s*:').hasMatch(source));
}

bool isStandaloneList(String path, String source) =>
    !engineConstruction.hasMatch(source) &&
    (directListConstruction.hasMatch(source) ||
        (isPresentation(path) && hasManualList(path, source))) &&
    !embeddedListContexts.containsKey(path);

bool isCompositeDocument(String path, String source) {
  if (!screenName.hasMatch(path) || engineConstruction.hasMatch(source)) {
    return false;
  }
  final hasForm = source.contains('FormPageTemplate(');
  final hasDocumentFrame =
      source.contains('AppPageBody(') ||
      source.contains('DetailPageTemplate(') ||
      hasForm;
  final ownsDocumentEditor =
      hasDocumentFrame && RegExp(r'\b\w+EditorCubit\b').hasMatch(source);
  final ownsCashierWorkspace =
      source.contains('PosLayout(') &&
      (RegExp(r'\bPosController\b').hasMatch(source) ||
          (hasForm && source.contains('layoutBuilder:')));
  return ownsDocumentEditor || ownsCashierWorkspace;
}

// A direct feature-owned AppFormDialog remains a deviation even when the
// same file also has a shared editor; it can still bypass the lifecycle.
bool hasDirectEditor(String source) => _directDialog.hasMatch(source);

/// Each deprecated use has its own detector so migrating it retires the record.
/// Removed wrappers and raw controls are also guarded by their existing tests.
Set<String> deprecatedUses(String path, String source) => {
  if (RegExp(
    r'\b(?:AppLookupPicker|LookupMultiPicker|LookupSinglePicker|'
    r'LookupFilterBar|CategorySelectionPicker)\b',
  ).hasMatch(source))
    'removed_lookup',
  if (RegExp(
    r'\bAppQuickCreateDialog\b|app_quick_create_dialog\.dart',
  ).hasMatch(source))
    'quick_create',
  if (RegExp(r'\bhideDeleteWhenCannotDelete\s*:').hasMatch(source))
    'hide_delete',
  if (_directDialog.hasMatch(source) &&
      RegExp(r'\bonReset\s*:').hasMatch(source))
    'form_reset',
  // Enum fields and fixed filter bars are legitimate SearchableDropdown uses.
  // Numeric IDs / reference options in editors and screens are entity picks.
  if ((path.contains('/dialogs/') ||
          path.contains('_editor_') ||
          screenName.hasMatch(path)) &&
      RegExp(
        r'\bSearchableDropdown\s*<(?:int|\w+(?:Option|Reference))>'
        r'\s*\(',
      ).hasMatch(source))
    'entity_dropdown',
  if (screenName.hasMatch(path) &&
      RegExp(
        r'import\s+[^;]*(?:list_page_template\.dart|'
        r'show\s+ListPageTemplate)\b',
      ).hasMatch(source))
    'legacy_list_import',
};

Set<String> crudScreenEngineViolations(Map<String, String> sources) => {
  for (final entry in sources.entries)
    if (isStandaloneList(entry.key, entry.value) &&
        !listExceptions.any((exception) => exception.path == entry.key))
      entry.key,
};
