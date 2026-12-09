import 'dart:async';
import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_image_url_resolver.dart';
import 'package:accounting_software/app/core/foundation/image/image_policy.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/core/foundation/image/image_validation.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/localization/keys/image_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/presentation/localization/images_keys.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';

const productImagePolicy = ImagePolicy(
  maxBytes: 5 * 1024 * 1024,
  allowedMimeTypes: {'image/jpeg', 'image/png', 'image/webp'},
);

class ProductImageEntry {
  const ProductImageEntry({
    this.id,
    this.tempId,
    this.productColorId,
    required this.storagePath,
    this.imageType = 'other',
    this.altText,
    this.isPrimary = false,
    this.sortOrder = 0,
    this.deleted = false,
  });

  final int? id;
  final String? tempId;
  final int? productColorId;
  final String storagePath;
  final String imageType;
  final String? altText;
  final bool isPrimary;
  final int sortOrder;
  final bool deleted;

  String get key => id == null ? 'temp:$tempId' : 'id:$id';
  String get publicUrl => ProductImageUrlResolver.resolve(storagePath) ?? '';

  ProductImageEntry copyWith({
    int? id,
    String? tempId,
    String? imageType,
    String? altText,
    bool clearAltText = false,
    bool? isPrimary,
    int? sortOrder,
    bool? deleted,
  }) => ProductImageEntry(
    id: id ?? this.id,
    tempId: tempId ?? this.tempId,
    productColorId: productColorId,
    storagePath: storagePath,
    imageType: imageType ?? this.imageType,
    altText: clearAltText ? null : altText ?? this.altText,
    isPrimary: isPrimary ?? this.isPrimary,
    sortOrder: sortOrder ?? this.sortOrder,
    deleted: deleted ?? this.deleted,
  );
}

abstract class ProductImagesSectionBase extends ChangeNotifier
    implements ProductSection {
  ProductImagesSectionBase({
    required this.productId,
    required this.api,
    required this.cleanup,
    Random? random,
  }) : _random = random ?? Random.secure();

  final int productId;
  final IApiClient api;
  final ProductStorageCleanup cleanup;
  final Random _random;

  bool loading = true;
  bool failed = false;
  bool cleanupFailed = false;
  List<ProductImageEntry> images = const [];
  List<ProductImageEntry> _baseline = const [];
  List<ProductImageEntry>? _submittedImages;
  final List<String> _pendingUploads = [];
  final Map<String, String> _pathByPublicUrl = {};

  List<String> get pendingUploads => List.unmodifiable(_pendingUploads);
  List<ProductImageEntry> get visibleImages {
    final active = images.where((item) => !item.deleted).toList();
    active.sort((left, right) {
      final colorOrder = (left.productColorId ?? 0).compareTo(right.productColorId ?? 0);
      if (colorOrder != 0) return colorOrder;
      final order = left.sortOrder.compareTo(right.sortOrder);
      return order != 0 ? order : (left.id ?? 0).compareTo(right.id ?? 0);
    });
    return List.unmodifiable(active);
  }

  @override
  bool get isDirty => !_sameImages(images, _baseline);
  @override
  int get dirtyChanges => isDirty ? 1 : 0;

  String folderForUpload({int? productColorId});
  Future<void> load();

  Future<Either<Failure, String>> uploadImage(
    ImageUpload image, {
    int? productColorId,
  }) async {
    final validation = ImageValidation.validate(image, productImagePolicy);
    if (!validation.isValid) {
      return Left(
        ValidationFailure(
          messageKey: validation.status == ImageValidationStatus.tooLarge
              ? ImageKeys.tooLarge
              : ImageKeys.unsupportedType,
        ),
      );
    }
    final extension = switch (image.normalizedMimeType) {
      'image/jpeg' => 'jpg',
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => null,
    };
    if (extension == null) {
      return const Left(ValidationFailure(messageKey: ImageKeys.unsupportedType));
    }
    final path = '${folderForUpload(productColorId: productColorId)}/${encodePathSegment(_uuid())}.${encodePathSegment(extension)}';
    final url = '${AppConfig.baseUrl}/storage/v1/object/public/product-images/$path';
    try {
      final result = await api.post<String>(
        AppEndpoint('/storage/v1/object/product-images/$path'),
        data: image.bytes,
        options: Options(
          headers: {
            'Content-Type': image.normalizedMimeType,
            'x-upsert': 'false',
          },
        ),
        fromJson: (_) => url,
        requiresAuth: true,
      );
      return result.toEither().map((_) {
        _pendingUploads.add(path);
        _pathByPublicUrl[url] = path;
        cleanupFailed = false;
        notifyListeners();
        return url;
      });
    } catch (_) {
      return const Left(UnexpectedFailure());
    }
  }

  void addImage(String url, {int? productColorId}) {
    final path = _pathByPublicUrl[url];
    if (path == null) return;
    final group = visibleImages.where((item) => item.productColorId == productColorId).toList();
    images = [
      ...images,
      ProductImageEntry(
        tempId: _uuid(),
        productColorId: productColorId,
        storagePath: path,
        isPrimary: group.isEmpty,
        sortOrder: group.length,
      ),
    ];
    notifyListeners();
  }

  void replaceImage(ProductImageEntry old, String url, {int? productColorId}) {
    if (!_pathByPublicUrl.containsKey(url)) return;
    final primary = old.isPrimary;
    if (old.id == null) {
      images = images.where((item) => item.key != old.key).toList();
      unawaitedCleanup([old.storagePath]);
    } else {
      images = [
        for (final item in images)
          if (item.key == old.key)
            item.copyWith(deleted: true, isPrimary: false)
          else
            item,
      ];
    }
    addImage(url, productColorId: productColorId);
    if (primary && images.isNotEmpty) setPrimary(images.last);
  }

  void removeImage(ProductImageEntry image) {
    if (image.id == null) {
      images = images.where((item) => item.key != image.key).toList();
      unawaitedCleanup([image.storagePath]);
    } else {
      images = [
        for (final item in images)
          if (item.key == image.key)
            item.copyWith(deleted: true, isPrimary: false)
          else
            item,
      ];
    }
    _normalizeOrder();
    notifyListeners();
  }

  void setPrimary(ProductImageEntry image) {
    if (image.deleted) return;
    images = [
      for (final item in images)
        item.productColorId != image.productColorId
            ? item
            : item.copyWith(isPrimary: !item.deleted && item.key == image.key),
    ];
    notifyListeners();
  }

  void moveImage(ProductImageEntry image, int delta) {
    final active = visibleImages
        .where((item) => item.productColorId == image.productColorId)
        .toList();
    final index = active.indexWhere((item) => item.key == image.key);
    final target = index + delta;
    if (index < 0 || target < 0 || target >= active.length) return;
    final moved = active.removeAt(index);
    active.insert(target, moved);
    final order = {for (var i = 0; i < active.length; i++) active[i].key: i};
    images = [
      for (final item in images)
        item.copyWith(sortOrder: order[item.key] ?? item.sortOrder),
    ];
    notifyListeners();
  }

  void updateAltText(ProductImageEntry image, String value) {
    images = [
      for (final item in images)
        if (item.key == image.key)
          item.copyWith(
            altText: value.trim().isEmpty ? null : value.trim(),
            clearAltText: value.trim().isEmpty,
          )
        else
          item,
    ];
    notifyListeners();
  }

  void updateImageType(ProductImageEntry image, String value) {
    images = [
      for (final item in images)
        if (item.key == image.key) item.copyWith(imageType: value) else item,
    ];
    notifyListeners();
  }

  void _normalizeOrder() {
    final active = visibleImages;
    final owners = active.map((item) => item.productColorId).toSet();
    final order = <String, int>{};
    final primary = <String, bool>{};
    for (final owner in owners) {
      final group = active.where((item) => item.productColorId == owner).toList();
      final hasPrimary = group.any((item) => item.isPrimary);
      for (var index = 0; index < group.length; index++) {
        order[group[index].key] = index;
        primary[group[index].key] = hasPrimary
            ? group[index].isPrimary
            : index == 0;
      }
    }
    for (final item in images.where((item) => item.deleted)) {
      primary[item.key] = false;
    }
    images = [
      for (final item in images)
        item.copyWith(
          sortOrder: order[item.key] ?? item.sortOrder,
          isPrimary: primary[item.key] ?? item.isPrimary,
        ),
    ];
  }

  @override
  List<SectionIssue> validate() {
    final active = visibleImages;
    if (sectionKey == ProductSectionKey.productImages) {
      if (active.isNotEmpty && active.where((item) => item.isPrimary).length != 1) {
        return [SectionIssue(sectionKey: sectionKey, messageKey: ProductImagesKeys.primaryRequired)];
      }
      return const [];
    }
    final colorIds = active.map((item) => item.productColorId).whereType<int>().toSet();
    for (final colorId in colorIds) {
      final group = active.where((item) => item.productColorId == colorId);
      if (group.where((item) => item.isPrimary).length != 1) {
        return [SectionIssue(sectionKey: sectionKey, messageKey: ProductImagesKeys.primaryRequired, fieldKey: colorId.toString())];
      }
    }
    return const [];
  }

  @override
  Map<String, Object?> buildPayload() {
    _submittedImages = List.unmodifiable(images);
    final baselineByKey = {for (final item in _baseline) item.key: item};
    final changed = <Map<String, Object?>>[];
    for (final image in images) {
      final previous = baselineByKey[image.key];
      if (image.deleted) {
        if (image.id != null) changed.add({'id': image.id, 'delete': true});
      } else if (previous == null || !_sameImage(image, previous)) {
        changed.add({
          if (image.id != null) 'id': image.id,
          if (image.tempId != null) 'temp_id': image.tempId,
          if (image.productColorId != null)
            'product_color_id': image.productColorId,
          'image_url': image.storagePath,
          'image_type': image.imageType,
          'alt_text': image.altText,
          'is_primary': image.isPrimary,
          'sort_order': image.sortOrder,
        });
      }
    }
    changed.sort((left, right) {
      final leftPrimary = left['is_primary'] == true && left['delete'] != true;
      final rightPrimary = right['is_primary'] == true && right['delete'] != true;
      return leftPrimary == rightPrimary ? 0 : (leftPrimary ? 1 : -1);
    });
    return {sectionKey.payloadKey: changed};
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    final submitted = _submittedImages ?? images;
    final idMap = sectionKey == ProductSectionKey.productImages
        ? result.productImageIdMap
        : result.colorImageIdMap;
    final deletedKeys = submitted
        .where((item) => item.deleted && item.id != null)
        .map((item) => item.key)
        .toSet();

    ProductImageEntry withMappedId(ProductImageEntry item) {
      final mapped = item.tempId == null ? null : idMap[item.tempId];
      return ProductImageEntry(
        id: item.id ?? mapped,
        tempId: mapped == null ? item.tempId : null,
        productColorId: item.productColorId,
        storagePath: item.storagePath,
        imageType: item.imageType,
        altText: item.altText,
        isPrimary: item.isPrimary,
        sortOrder: item.sortOrder,
        deleted: item.deleted,
      );
    }

    _baseline = List.unmodifiable([
      for (final item in submitted)
        if (!item.deleted) withMappedId(item),
    ]);
    images = [
      for (final item in images)
        if (!deletedKeys.contains(item.key)) withMappedId(item),
    ];
    for (final item in submitted.where((item) => !item.deleted)) {
      _pendingUploads.remove(item.storagePath);
      _pathByPublicUrl.remove(item.publicUrl);
    }
    _submittedImages = null;
    notifyListeners();
  }

  @override
  void discard() {
    images = List.unmodifiable(_baseline);
    _submittedImages = null;
    notifyListeners();
    unawaitedCleanup(List.of(_pendingUploads));
  }

  Future<void> retryPendingCleanup() => cleanupPendingUploads();

  Future<void> cleanupPendingUploads() async {
    final activePaths = visibleImages.map((item) => item.storagePath).toSet();
    final candidates = _pendingUploads.where((path) => !activePaths.contains(path)).toSet();
    if (candidates.isEmpty) {
      cleanupFailed = false;
      notifyListeners();
      return;
    }
    final Set<String>? references;
    try {
      references = await _readReferencedPaths();
    } catch (_) {
      cleanupFailed = true;
      notifyListeners();
      return;
    }
    if (references == null) {
      cleanupFailed = true;
      notifyListeners();
      return;
    }
    final referenced = candidates.where(references.contains).toSet();
    _pendingUploads.removeWhere(referenced.contains);
    final safeToDelete = candidates.difference(referenced);
    if (safeToDelete.isNotEmpty) {
      try {
        await cleanup.deletePaths(safeToDelete.toList());
        _pendingUploads.removeWhere(safeToDelete.contains);
        _pathByPublicUrl.removeWhere((_, path) => safeToDelete.contains(path));
        cleanupFailed = false;
      } catch (_) {
        cleanupFailed = true;
      }
    } else {
      cleanupFailed = false;
    }
    notifyListeners();
  }

  void unawaitedCleanup(List<String> paths) {
    if (paths.isNotEmpty) unawaited(_cleanupSelected(paths));
  }

  Future<void> _cleanupSelected(List<String> paths) async {
    final Set<String>? references;
    try {
      references = await _readReferencedPaths();
    } catch (_) {
      cleanupFailed = true;
      notifyListeners();
      return;
    }
    if (references == null) {
      cleanupFailed = true;
      notifyListeners();
      return;
    }
    // Only objects created by this unsaved section are eligible for deletion.
    final selected = paths.where(_pendingUploads.contains).toSet();
    if (selected.isEmpty) return;
    final referenced = selected.where(references.contains).toSet();
    _pendingUploads.removeWhere(referenced.contains);
    _pathByPublicUrl.removeWhere((_, path) => referenced.contains(path));
    final safeToDelete = selected.difference(referenced);
    if (safeToDelete.isNotEmpty) {
      try {
        await cleanup.deletePaths(safeToDelete.toList());
        _pendingUploads.removeWhere(safeToDelete.contains);
        _pathByPublicUrl.removeWhere((_, path) => safeToDelete.contains(path));
      } catch (_) {
        cleanupFailed = true;
        notifyListeners();
        return;
      }
    }
    cleanupFailed = false;
    notifyListeners();
  }

  Future<Set<String>?> _readReferencedPaths() async {
    final products = await api.get<List<Map<String, dynamic>>>(
      const AppEndpoint('/rest/v1/product_images'),
      queryParameters: {'select': 'image_url', 'product_id': 'eq.$productId'},
      fromJsonList: _maps,
      requiresAuth: true,
    );
    final productPaths = <String>{};
    final productsOk = products.when(
      success: (rows) {
        for (final row in rows) {
          final path = _storagePath(row['image_url']);
          if (path != null) productPaths.add(path);
        }
        return true;
      },
      failure: (_) => false,
    );
    if (!productsOk) return null;

    final colors = await api.get<List<Map<String, dynamic>>>(
      const AppEndpoint('/rest/v1/color_images'),
      queryParameters: {
        'select': 'image_url,product_colors!inner(product_id)',
        'product_colors.product_id': 'eq.$productId',
      },
      fromJsonList: _maps,
      requiresAuth: true,
    );
    final colorPaths = <String>{};
    final colorsOk = colors.when(
      success: (rows) {
        for (final row in rows) {
          final path = _storagePath(row['image_url']);
          if (path != null) colorPaths.add(path);
        }
        return true;
      },
      failure: (_) => false,
    );
    if (!colorsOk) return null;
    return {...productPaths, ...colorPaths};
  }

  static List<Map<String, dynamic>> _maps(List<dynamic> rows) => [
    for (final row in rows)
      if (row is Map) Map<String, dynamic>.from(row),
  ];

  static int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  static String? _storagePath(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value);
    final raw = uri != null && uri.hasScheme ? uri.path : value;
    const marker = '/storage/v1/object/public/product-images/';
    final index = raw.indexOf(marker);
    final path = index < 0 ? raw : raw.substring(index + marker.length);
    return path.isEmpty ? null : path;
  }

  static bool _sameImages(
    List<ProductImageEntry> left,
    List<ProductImageEntry> right,
  ) {
    if (left.length != right.length) return false;
    final byKey = {for (final item in right) item.key: item};
    return left.every((item) => _sameImage(item, byKey[item.key]));
  }

  static bool _sameImage(ProductImageEntry left, ProductImageEntry? right) =>
      right != null &&
      left.id == right.id &&
      left.tempId == right.tempId &&
      left.productColorId == right.productColorId &&
      left.storagePath == right.storagePath &&
      left.imageType == right.imageType &&
      left.altText == right.altText &&
      left.isPrimary == right.isPrimary &&
      left.sortOrder == right.sortOrder &&
      left.deleted == right.deleted;

  String _uuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

class ProductImagesSection extends ProductImagesSectionBase {
  ProductImagesSection({
    required super.productId,
    required super.api,
    required super.cleanup,
    super.random,
  });

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.productImages;
  @override
  String folderForUpload({int? productColorId}) =>
      'products/${encodePathSegment(productId.toString())}';

  @override
  Future<void> load() async {
    loading = true;
    failed = false;
    notifyListeners();
    try {
      final result = await api.get<List<Map<String, dynamic>>>(
      const AppEndpoint('/rest/v1/product_images'),
      queryParameters: {
        'select': 'id,product_id,image_url,image_type,alt_text,is_primary,sort_order',
        'product_id': 'eq.$productId',
        'order': 'sort_order.asc,id.asc',
      },
      fromJsonList: ProductImagesSectionBase._maps,
      requiresAuth: true,
    );
        result.when(
      success: (rows) {
        images = [
          for (final row in rows)
            ProductImageEntry(
              id: ProductImagesSectionBase._asInt(row['id']),
              storagePath: ProductImagesSectionBase._storagePath(row['image_url']) ?? '',
              imageType: '${row['image_type'] ?? 'other'}',
              altText: row['alt_text'] as String?,
              isPrimary: row['is_primary'] == true,
              sortOrder: ProductImagesSectionBase._asInt(row['sort_order']) ?? 0,
            ),
        ];
        _baseline = List.unmodifiable(images);
      },
      failure: (_) => failed = true,
      );
    } catch (_) {
      failed = true;
    }
    loading = false;
    notifyListeners();
  }
}

class ProductColorImagesSection extends ProductImagesSectionBase {
  bool _hasLoaded = false;

  ProductColorImagesSection({
    required super.productId,
    required super.api,
    required super.cleanup,
    super.random,
  });

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.colorImages;
  @override
  String folderForUpload({int? productColorId}) =>
      'colors/${encodePathSegment(productColorId.toString())}';

  @override
  Future<Either<Failure, String>> uploadImage(
    ImageUpload image, {
    int? productColorId,
  }) {
    if (productColorId == null || productColorId <= 0) {
      return Future.value(const Left(ValidationFailure(messageKey: ProductImagesKeys.saveProductFirst)));
    }
    return super.uploadImage(image, productColorId: productColorId);
  }

  Future<void> loadForColors(List<int> colorIds) async {
    final ids = colorIds.toSet().toList()..sort();
    loading = true;
    failed = false;
    notifyListeners();
    if (ids.isEmpty) {
      if (!_hasLoaded) {
        images = const [];
        _baseline = const [];
        _hasLoaded = true;
      }
      loading = false;
      notifyListeners();
      return;
    }
    try {
      final result = await api.get<List<Map<String, dynamic>>>(
      const AppEndpoint('/rest/v1/color_images'),
      queryParameters: {
        'select': 'id,product_color_id,image_url,image_type,alt_text,is_primary,sort_order',
        'product_color_id': 'in.(${ids.join(',')})',
        'order': 'product_color_id.asc,sort_order.asc,id.asc',
      },
      fromJsonList: ProductImagesSectionBase._maps,
      requiresAuth: true,
    );
    result.when(
      success: (rows) {
        images = [
          for (final row in rows)
            ProductImageEntry(
              id: ProductImagesSectionBase._asInt(row['id']),
              productColorId: ProductImagesSectionBase._asInt(row['product_color_id']),
              storagePath: ProductImagesSectionBase._storagePath(row['image_url']) ?? '',
              imageType: '${row['image_type'] ?? 'other'}',
              altText: row['alt_text'] as String?,
              isPrimary: row['is_primary'] == true,
              sortOrder: ProductImagesSectionBase._asInt(row['sort_order']) ?? 0,
            ),
        ];
        _baseline = List.unmodifiable(images);
        _hasLoaded = true;
      },
      failure: (_) => failed = true,
      );
    } catch (_) {
      failed = true;
    }
    loading = false;
    notifyListeners();
  }

  @override
  Future<void> load() => loadForColors(const []);
}
