import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

enum ReviewItemState {
  blocking,
  optionalMissing,
  notApplicable,
  notStarted,
  complete,
  unknown,
}

enum ReviewMissingKind { attribute, optionSet }

class ReviewItem extends Equatable {
  const ReviewItem({
    required this.code,
    required this.state,
    this.count,
    this.target,
    this.summary,
  });
  final String code;
  final ReviewItemState state;
  final int? count;
  final ProductDetailsLocation? target;
  final String? summary;
  @override
  List<Object?> get props => [code, state, count, target, summary];
}

class ReviewStep extends Equatable {
  const ReviewStep({
    required this.code,
    required this.titleKey,
    required this.items,
    this.target,
  });
  final String code;
  final String titleKey;
  final List<ReviewItem> items;
  final ProductDetailsLocation? target;
  bool get isComplete =>
      items.isNotEmpty &&
      items.every((item) => item.state == ReviewItemState.complete);
  @override
  List<Object?> get props => [code, titleKey, items, target];
}

class MissingRequiredItem extends Equatable {
  const MissingRequiredItem({
    required this.kind,
    required this.itemId,
    required this.name,
  });
  final ReviewMissingKind kind;
  final int itemId;
  final String name;
  @override
  List<Object?> get props => [kind, itemId, name];
}

class ProductReviewSnapshot extends Equatable {
  const ProductReviewSnapshot({
    required this.status,
    required this.updatedAt,
    required this.steps,
    required this.missingRequired,
    required this.advisoryGaps,
  });
  final String status;
  final DateTime updatedAt;
  final List<ReviewStep> steps;
  final List<MissingRequiredItem> missingRequired;
  final List<String> advisoryGaps;

  static const _blockingUnknownCodes = {
    'name',
    'product_type',
    'primary_category',
    'required_attributes',
  };

  bool get hasUnknownBlockingItems => steps
      .expand((step) => step.items)
      .any(
        (item) =>
            item.state == ReviewItemState.unknown &&
            _blockingUnknownCodes.contains(item.code),
      );

  bool get hasBlockingItems => steps
      .expand((step) => step.items)
      .any((item) => item.state == ReviewItemState.blocking);

  bool get canPublish => !hasBlockingItems && !hasUnknownBlockingItems;

  @override
  List<Object?> get props => [
    status,
    updatedAt,
    steps,
    missingRequired,
    advisoryGaps,
  ];
}
