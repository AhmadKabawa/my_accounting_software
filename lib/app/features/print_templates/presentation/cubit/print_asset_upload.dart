import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload_cubit.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/platform/image_picker/image_picker_port.dart';
import 'package:dartz/dartz.dart';

import '../../domain/print_asset_repository.dart';
import '../../domain/print_image_policy.dart';
import '../localization/print_template_editor_keys.dart';

ImageUploadCubit createPrintAssetUpload({
  required ImagePickerPort picker,
  required PrintAssetRepository repository,
}) => ImageUploadCubit(
  picker: picker,
  policy: printImagePolicy,
  uploader: (image) async {
    final result = await repository.upload(
      name: image.fileName,
      bytes: image.bytes,
    );
    return result.when<Either<Failure, String>>(
      success: Right.new,
      failure: (error) {
        final key = switch (error) {
          ApiException(errorCode: 'PRINT_IMAGE_PICK_TOO_LARGE') =>
            PrintTemplateEditorKeys.uploadPickTooLarge,
          ApiException(errorCode: 'PRINT_IMAGE_TOO_LARGE') =>
            PrintTemplateEditorKeys.uploadTooLarge,
          ApiException(errorCode: 'PRINT_IMAGE_UNSUPPORTED_FORMAT') =>
            PrintTemplateEditorKeys.uploadUnsupportedFormat,
          ApiException(errorCode: 'PRINT_IMAGE_DIMENSIONS') =>
            PrintTemplateEditorKeys.uploadDimensions,
          ApiException(errorCode: 'PRINT_IMAGE_CORRUPT') =>
            PrintTemplateEditorKeys.uploadCorrupt,
          ApiException(type: ApiExceptionType.forbidden) =>
            PrintTemplateEditorKeys.uploadPermissionDenied,
          ApiException(
            type: ApiExceptionType.noInternet ||
                ApiExceptionType.timeout ||
                ApiExceptionType.cancelled,
          ) =>
            PrintTemplateEditorKeys.uploadNetworkFailed,
          _ => PrintTemplateEditorKeys.uploadFailed,
        };
        return Left(UnexpectedFailure(messageKey: key));
      },
    );
  },
);
