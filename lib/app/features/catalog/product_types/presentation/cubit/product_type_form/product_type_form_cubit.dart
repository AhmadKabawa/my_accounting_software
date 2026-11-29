import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_draft.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_types_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_type_links_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_option_set_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_form/product_type_form_effect.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

enum ProductTypeFormStatus { idle, saving }

class ProductTypeFormCubit
    extends BaseCubit<ProductTypeFormStatus, ProductTypeFormEffect> {
  ProductTypeFormCubit({
    required ProductTypesRepository repository,
    required ProductTypeLinksRepository linksRepository,
    required FlashMessages flashMessages,
  }) : _repository = repository,
       _linksRepository = linksRepository,
       _flashMessages = flashMessages,
       super(ProductTypeFormStatus.idle);

  final ProductTypesRepository _repository;
  final ProductTypeLinksRepository _linksRepository;
  final FlashMessages _flashMessages;

  Future<void> save({
    required ProductTypeDraft draft,
    int? id,
    int? copyFromProductTypeId,
  }) async {
    if (state == ProductTypeFormStatus.saving || isClosed) return;
    emit(ProductTypeFormStatus.saving);

    _ProductTypeLinksSnapshot? snapshot;
    if (copyFromProductTypeId != null) {
      final source = await _loadLinks(copyFromProductTypeId);
      if (source.failure != null || source.snapshot == null) {
        if (!isClosed) {
          emitEffect(
            ProductTypeSaveFailedEffect(
              source.failure?.messageKey ?? ProductTypesKeys.copyFailed,
            ),
          );
          emit(ProductTypeFormStatus.idle);
        }
        return;
      }
      snapshot = source.snapshot;
    }

    final result = id == null
        ? await _repository.create(draft)
        : await _repository.update(id: id, draft: draft);
    if (isClosed) return;

    final failure = result.fold((value) => value, (_) => null);
    if (failure != null) {
      emitEffect(ProductTypeSaveFailedEffect(_messageKey(failure)));
      emit(ProductTypeFormStatus.idle);
      return;
    }

    final productType = result.getOrElse(() => throw StateError('Unreachable'));
    if (snapshot != null) {
      final copyFailure = await _copyLinks(snapshot, productType.id);
      if (copyFailure != null) {
        final cleanupLinks = await _linksRepository.deleteAllProductTypeLinks(
          productType.id,
        );
        final cleanupType = await _repository.delete(productType.id);
        final rollbackFailed =
            cleanupLinks.isLeft() || cleanupType.isLeft();
        if (!isClosed) {
          emitEffect(
            ProductTypeSaveFailedEffect(
              rollbackFailed
                  ? ProductTypesKeys.copyRollbackFailed
                  : ProductTypesKeys.copyFailed,
            ),
          );
          emit(ProductTypeFormStatus.idle);
        }
        return;
      }
    }

    if (isClosed) return;
    emitEffect(ProductTypeSavedEffect(productType));
    _flashMessages.post(ProductTypesKeys.saved, MessageType.success);
    emit(ProductTypeFormStatus.idle);
  }

  Future<_ProductTypeLinksLoadResult> _loadLinks(int productTypeId) async {
    final sizeGroups = await _linksRepository.getSizeGroupLinks(productTypeId);
    final sizeFailure = sizeGroups.fold((failure) => failure, (_) => null);
    if (sizeFailure != null) return _ProductTypeLinksLoadResult.failure(sizeFailure);

    final attributes = await _linksRepository.getAttributeLinks(productTypeId);
    final attributeFailure = attributes.fold(
      (failure) => failure,
      (_) => null,
    );
    if (attributeFailure != null) {
      return _ProductTypeLinksLoadResult.failure(attributeFailure);
    }

    final optionSets = await _linksRepository.getOptionSetLinks(productTypeId);
    final optionFailure = optionSets.fold((failure) => failure, (_) => null);
    if (optionFailure != null) {
      return _ProductTypeLinksLoadResult.failure(optionFailure);
    }

    final careInstructions = await _linksRepository.getCareInstructionLinks(
      productTypeId,
    );
    final careFailure = careInstructions.fold((failure) => failure, (_) => null);
    if (careFailure != null) {
      return _ProductTypeLinksLoadResult.failure(careFailure);
    }

    return _ProductTypeLinksLoadResult.success(
      _ProductTypeLinksSnapshot(
        sizeGroups: sizeGroups.getOrElse(() => const []),
        attributes: attributes.getOrElse(() => const []),
        optionSets: optionSets.getOrElse(() => const []),
        careInstructions: careInstructions.getOrElse(() => const []),
      ),
    );
  }

  Future<Failure?> _copyLinks(
    _ProductTypeLinksSnapshot snapshot,
    int targetProductTypeId,
  ) async {
    for (final link in snapshot.sizeGroups) {
      final result = await _linksRepository.createSizeGroupLink({
        'product_type_id': targetProductTypeId,
        'size_group_id': link.sizeGroupId,
        'gender_id': link.genderId,
        'is_default': link.isDefault,
        'sort_order': link.sortOrder,
      });
      final failure = result.fold((value) => value, (_) => null);
      if (failure != null) return failure;
    }
    for (final link in snapshot.attributes) {
      final result = await _linksRepository.createAttributeLink({
        'product_type_id': targetProductTypeId,
        'attribute_id': link.attributeId,
        'is_required': link.isRequired,
        'sort_order': link.sortOrder,
      });
      final failure = result.fold((value) => value, (_) => null);
      if (failure != null) return failure;
    }
    for (final link in snapshot.optionSets) {
      final result = await _linksRepository.createOptionSetLink({
        'product_type_id': targetProductTypeId,
        'option_set_id': link.optionSetId,
        'is_required': link.isRequired,
        'sort_order': link.sortOrder,
      });
      final failure = result.fold((value) => value, (_) => null);
      if (failure != null) return failure;
    }
    for (final link in snapshot.careInstructions) {
      final result = await _linksRepository.createCareInstructionLink({
        'product_type_id': targetProductTypeId,
        'care_instruction_id': link.careInstruction.id,
        'is_required': link.isRequired,
        'sort_order': link.sortOrder,
      });
      final failure = result.fold((value) => value, (_) => null);
      if (failure != null) return failure;
    }
    return null;
  }

  AppKey _messageKey(Failure failure) => failure.messageKey;
}


class _ProductTypeLinksSnapshot {
  const _ProductTypeLinksSnapshot({
    required this.sizeGroups,
    required this.attributes,
    required this.optionSets,
    required this.careInstructions,
  });

  final List<ProductTypeSizeGroupLink> sizeGroups;
  final List<ProductTypeAttributeLink> attributes;
  final List<ProductTypeOptionSetLink> optionSets;
  final List<ProductTypeCareInstructionLink> careInstructions;
}

class _ProductTypeLinksLoadResult {
  const _ProductTypeLinksLoadResult._({this.snapshot, this.failure});

  factory _ProductTypeLinksLoadResult.success(
    _ProductTypeLinksSnapshot snapshot,
  ) => _ProductTypeLinksLoadResult._(snapshot: snapshot);

  factory _ProductTypeLinksLoadResult.failure(Failure failure) =>
      _ProductTypeLinksLoadResult._(failure: failure);

  final _ProductTypeLinksSnapshot? snapshot;
  final Failure? failure;
}
