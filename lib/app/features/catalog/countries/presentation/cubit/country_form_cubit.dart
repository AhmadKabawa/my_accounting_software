import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_draft.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/repositories/countries_repository.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';

sealed class CountryFormState extends Equatable {
  const CountryFormState();
}

final class CountryFormIdle extends CountryFormState {
  const CountryFormIdle();
  @override
  List<Object?> get props => [];
}

final class CountryFormSaving extends CountryFormState {
  const CountryFormSaving();
  @override
  List<Object?> get props => [];
}

sealed class CountryFormEffect {
  const CountryFormEffect();
}

final class CountrySavedEffect extends CountryFormEffect {
  const CountrySavedEffect(this.id);
  final int id;
}

final class CountrySaveFailedEffect extends CountryFormEffect {
  const CountrySaveFailedEffect(this.messageKey);
  final AppKey messageKey;
}

class CountryFormCubit extends BaseCubit<CountryFormState, CountryFormEffect> {
  CountryFormCubit({
    required CountriesRepository repository,
    required FlashMessages flashMessages,
  }) : _repository = repository,
       _flash = flashMessages,
       super(const CountryFormIdle());

  final CountriesRepository _repository;
  final FlashMessages _flash;

  Future<void> save({required CountryDraft draft, int? id}) async {
    if (state is CountryFormSaving || isClosed) return;
    emit(const CountryFormSaving());
    final result = id == null
        ? await _repository.createCountry(draft)
        : await _repository.updateCountry(id: id, draft: draft);
    if (isClosed) return;
    result.fold(
      (failure) => emitEffect(
        CountrySaveFailedEffect(
          failure.statusCode == 409
              ? CountriesKeys.duplicateError
              : failure.messageKey,
        ),
      ),
      (country) {
        emitEffect(CountrySavedEffect(country.id));
        _flash.post(CountriesKeys.saved, MessageType.success);
      },
    );
    if (!isClosed) emit(const CountryFormIdle());
  }
}
