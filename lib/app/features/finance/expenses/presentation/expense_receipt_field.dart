import 'package:flutter/material.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/core/localization/keys/image_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image_upload/app_image_upload_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_logo_thumb/app_logo_thumb.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';

class ExpenseReceiptField extends StatefulWidget {
  const ExpenseReceiptField({
    super.key,
    required this.receipts,
    required this.branch,
    required this.value,
    required this.onChanged,
    required this.onBusy,
  });
  final ExpenseReceipts receipts;
  final int branch;
  final String? value;
  final void Function(String? path, String? url) onChanged;
  final ValueChanged<bool> onBusy;
  @override
  State<ExpenseReceiptField> createState() => _ExpenseReceiptFieldState();
}

class _ExpenseReceiptFieldState extends State<ExpenseReceiptField> {
  String? _path;
  Future<Either<Failure, String>> _upload(ImageUpload image) async {
    final result = await widget.receipts.upload(widget.branch, image);
    return result.fold((failure) async => Left(failure), (path) async {
      final signed = await widget.receipts.preview(widget.branch, path);
      if (mounted && signed.isRight()) _path = path;
      return signed;
    });
  }

  @override
  Widget build(BuildContext context) => AppImageUploadField(
    value: widget.value,
    onChanged: (url) => widget.onChanged(url == null ? null : _path, url),
    label: ExpenseKeys.receipt.tr(context: context),
    policy: expenseReceiptPolicy,
    uploader: _upload,
    labels: const AppImageUploadFieldLabels(
      sectionTitle: ExpenseKeys.receipt,
      upload: ExpenseKeys.upload,
      replace: ExpenseKeys.replace,
      remove: ExpenseKeys.remove,
      dropHint: ImageKeys.dropHint,
    ),
    previewSize: AppLogoSize.large,
    onBusyChanged: widget.onBusy,
  );
}
