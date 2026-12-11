import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/failures/currency_failures.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
enum CurrencyFormStatus { idle,saving }
sealed class CurrencyFormEffect { const CurrencyFormEffect(); }
class CurrencySavedEffect extends CurrencyFormEffect { const CurrencySavedEffect(); }
class CurrencySaveFailedEffect extends CurrencyFormEffect { const CurrencySaveFailedEffect(this.messageKey,{this.fieldErrors=const {}}); final AppKey messageKey; final Map<String,AppKey> fieldErrors; }
class CurrencyFormCubit extends BaseCubit<CurrencyFormStatus,CurrencyFormEffect> {
 CurrencyFormCubit({required CurrenciesRepository repository,required FlashMessages flashMessages}):_repo=repository,_flash=flashMessages,super(CurrencyFormStatus.idle);
 final CurrenciesRepository _repo;final FlashMessages _flash;
 Future<void> save({required CurrencyDraft draft,int? id}) async {
  if(state==CurrencyFormStatus.saving||isClosed)return;emit(CurrencyFormStatus.saving);
  final result=id==null?await _repo.createCurrency(draft):await _repo.updateCurrency(id,draft);if(isClosed)return;
  result.fold((f){final fields=f is CurrencyFieldFailure?f.fieldErrors:<String,AppKey>{};emitEffect(CurrencySaveFailedEffect(f.messageKey,fieldErrors:fields));},(_){emitEffect(const CurrencySavedEffect());_flash.post(CurrenciesKeys.saved,MessageType.success);});
  if(!isClosed)emit(CurrencyFormStatus.idle);
 }
}