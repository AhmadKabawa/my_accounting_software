import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/print_templates/presentation/cubit/print_templates_list_cubit.dart';
import '../localization/print_template_editor_keys.dart';
import 'print_template_editor_asset_validator.dart';

final class PrintTemplateEditorSaveResult {
  const PrintTemplateEditorSaveResult({this.saved, this.errorKey});

  final StoredPrintTemplate? saved;
  final AppKey? errorKey;
}

abstract final class PrintTemplateEditorSaveService {
  static Future<PrintTemplateEditorSaveResult> save({
    required PrintTemplate draft,
    required PrintTemplatesListCubit cubit,
    required StoredPrintTemplate? original,
    required bool duplicate,
    required PrintStorageImageAssetResolver? assetResolver,
  }) async {
    final normalized = draft.copyWith(name: draft.name.trim());
    final decoded = PrintTemplateCodec.decode(PrintTemplateCodec.encode(normalized));
    if (decoded is! PrintTemplateDecoded) {
      return const PrintTemplateEditorSaveResult(
        errorKey: PrintTemplateEditorKeys.invalidTemplate,
      );
    }
    final assetsValid = await PrintTemplateEditorAssetValidator.validate(
      decoded.template,
      resolver: assetResolver,
    );
    if (!assetsValid) {
      return const PrintTemplateEditorSaveResult(
        errorKey: PrintTemplateEditorKeys.assetKeyUnavailable,
      );
    }
    final result = await cubit.saveTemplate(
      template: decoded.template,
      original: original,
      duplicate: duplicate,
    );
    return result.fold(
      (failure) => PrintTemplateEditorSaveResult(errorKey: failure.messageKey),
      (saved) => PrintTemplateEditorSaveResult(saved: saved),
    );
  }
}
