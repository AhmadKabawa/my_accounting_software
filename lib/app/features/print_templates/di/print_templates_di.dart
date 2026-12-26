import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';

import '../data/print_template_remote_data_source.dart';
import '../data/print_storage_asset_repository.dart';
import '../domain/print_asset_repository.dart';
import '../presentation/cubit/printer_settings_cubit.dart';
import '../presentation/cubit/print_templates_list_cubit.dart';

void initPrintTemplatesDI() {
  if (!sl.isRegistered<PrinterSettingsCubit>()) {
    sl.registerFactory<PrinterSettingsCubit>(
      () => PrinterSettingsCubit(
        loadDevices: sl<PrinterDeviceCatalog>().load,
        service: sl<PrintDocumentService>(),
      ),
    );
  }
  if (!sl.isRegistered<PrintTemplateRemoteSource>()) {
    sl.registerLazySingleton<PrintTemplateRemoteSource>(
      () => PrintTemplateRemoteDataSource(sl<IApiClient>()),
    );
  }
  if (!sl.isRegistered<PrintAssetRepository>()) {
    sl.registerLazySingleton<PrintAssetRepository>(
      () => PrintStorageAssetRepository(
        sl<IApiClient>(),
        sl<StorageImageUploader>(),
        sl<AccessCubit>(),
      ),
    );
  }
  if (!sl.isRegistered<PrintTemplatesListCubit>()) {
    sl.registerFactory<PrintTemplatesListCubit>(
      () => PrintTemplatesListCubit(
        repository: sl<PrintTemplateRepository>(),
        access: sl<AccessCubit>(),
        messages: sl<FlashMessages>(),
        countCustom: PrintTemplateRemoteDataSource(
          sl<IApiClient>(),
        ).countCustom,
      ),
    );
  }
}
