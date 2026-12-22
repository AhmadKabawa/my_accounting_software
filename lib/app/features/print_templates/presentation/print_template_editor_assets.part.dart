part of 'print_template_editor_screen.dart';

extension _PrintTemplateEditorAssets on _PrintTemplateEditorScreenState {
  List<String> get _assetKeys => {
    ..._uploadedKeys,
    ...?_bucketKeys,
    if (_bucketKeys == null) ...widget.cubit.existingAssetKeys,
  }.take(200).toList()..sort();

  bool get _canUpload =>
      sl.isRegistered<PrintAssetRepository>() &&
      widget.cubit.canManage &&
      !_readOnly;

  Future<void> _loadAssetKeys() async {
    if (!_canUpload) return;
    try {
      final result = await sl<PrintAssetRepository>().list();
      if (!mounted) return;
      if (result case ApiSuccess(:final data)) {
        _editPage(() => _bucketKeys = data);
      }
    } on Object {
      // The references already available in the editor remain usable.
    }
  }

  Future<String?> _uploadAsset() async {
    if (_uploading || !_canUpload) return null;
    _editPage(() => _uploading = true);
    AppKey failure;
    try {
      final selected = await pickPrintImage(
        maxBytes: PrintTemplateLimits.maxImageBytes,
      );
      if (selected == null || !mounted || !_canUpload) return null;
      final result = await sl<PrintAssetRepository>().upload(
        name: selected.name,
        bytes: selected.bytes,
      );
      if (!mounted || !_canUpload) return null;
      switch (result) {
        case ApiSuccess(:final data):
          _editPage(() => _uploadedKeys.add(data));
          return data;
        case ApiFailure(:final exception):
          if (exception is ApiException) {
            failure = switch (exception.errorCode) {
              'PRINT_IMAGE_TOO_LARGE' => PrintTemplateEditorKeys.uploadTooLarge,
              'PRINT_IMAGE_UNSUPPORTED_FORMAT' =>
                PrintTemplateEditorKeys.uploadUnsupportedFormat,
              'PRINT_IMAGE_DIMENSIONS' => PrintTemplateEditorKeys.uploadDimensions,
              'PRINT_IMAGE_CORRUPT' => PrintTemplateEditorKeys.uploadCorrupt,
              _ => switch (exception.type) {
                ApiExceptionType.forbidden =>
                  PrintTemplateEditorKeys.uploadPermissionDenied,
                ApiExceptionType.noInternet ||
                ApiExceptionType.timeout ||
                ApiExceptionType.cancelled =>
                  PrintTemplateEditorKeys.uploadNetworkFailed,
                _ => PrintTemplateEditorKeys.uploadFailed,
              },
            };
          } else {
            failure = PrintTemplateEditorKeys.uploadFailed;
          }
      }
    } on FormatException {
      failure = PrintTemplateEditorKeys.invalidUpload;
    } on Object {
      failure = PrintTemplateEditorKeys.uploadFailed;
    } finally {
      if (mounted) _editPage(() => _uploading = false);
    }
    if (mounted) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: failure,
        type: MessageType.error,
      );
    }
    return null;
  }
}
