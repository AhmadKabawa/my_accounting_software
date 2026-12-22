part of 'print_template_editor_screen.dart';

extension _PrintTemplateEditorAssets on _PrintTemplateEditorScreenState {
  List<String> get _assetKeys => {
    ..._uploadedKeys,
    ...?_bucketKeys,
    if (_bucketKeys == null) ...widget.cubit.existingAssetKeys,
  }.take(200).toList()..sort();

  bool get _canUpload =>
      sl.isRegistered<PrintAssetRepository>() &&
      sl.isRegistered<ImagePickerPort>() &&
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
    final upload = _assetUpload ??= createPrintAssetUpload(
      picker: sl<ImagePickerPort>(),
      repository: sl<PrintAssetRepository>(),
    );
    _editPage(() => _uploading = true);
    try {
      await upload.pickAndUpload();
      if (!mounted || !_canUpload) return null;
      switch (upload.state) {
        case ImageUploadUploaded(:final url):
          _editPage(() => _uploadedKeys.add(url));
          return url;
        case ImageUploadFailed(:final messageKey):
          final key = switch (messageKey) {
            ImageKeys.tooLarge => PrintTemplateEditorKeys.uploadPickTooLarge,
            ImageKeys.unsupportedType =>
              PrintTemplateEditorKeys.uploadUnsupportedFormat,
            _ => messageKey,
          };
          MessageViewWidgets.showMessage(
            context,
            messageKey: key,
            type: MessageType.error,
          );
        default:
          break;
      }
    } finally {
      if (mounted) _editPage(() => _uploading = false);
    }
    return null;
  }
}
