import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/image/image_policy.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';
import 'package:accounting_software/app/core/network/storage/storage_target.dart';

const expenseReceiptPolicy = ImagePolicy(
  maxBytes: 5 * 1024 * 1024,
  allowedMimeTypes: {'image/jpeg', 'image/png', 'image/webp'},
);

class ExpenseReceipts {
  const ExpenseReceipts(this.api, this.uploader);
  final IApiClient api;
  final StorageImageUploader uploader;
  static const bucket = 'expense-receipts';

  Future<Either<Failure, String>> upload(int branch, ImageUpload image) async =>
      (await uploader.uploadObjectKey(
        target: StorageTarget(bucket: bucket, folder: '$branch'),
        image: image,
      )).toEither();

  Future<Either<Failure, String>> preview(int branch, String path) async {
    if (!path.startsWith('$branch/') || path.contains('..')) {
      return const Left(PermissionFailure());
    }
    final result = await api.post<String>(
      AppEndpoint('/storage/v1/object/sign/$bucket/$path'),
      data: {'expiresIn': 300},
      fromJson: (json) {
        final relative = json['signedURL'] as String;
        if (!relative.startsWith('/object/sign/$bucket/')) {
          throw const FormatException('Unexpected receipt URL');
        }
        return '${AppConfig.baseUrl}/storage/v1$relative';
      },
    );
    return result.toEither();
  }
}
