import 'package:accounting_software/app/core/platform/scan/scan.dart';

class FakeScanService implements ScanService {
  FakeScanService({
    this.camera = false,
    this.result = const ScanCancelled(),
  });

  final bool camera;
  ScanResult result;
  int cameraCalls = 0;

  @override
  ScanCapabilities get capabilities => ScanCapabilities(
    keyboardWedge: true,
    camera: camera,
  );

  @override
  Future<ScanResult> scanWithCamera() async {
    cameraCalls++;
    return result;
  }
}
