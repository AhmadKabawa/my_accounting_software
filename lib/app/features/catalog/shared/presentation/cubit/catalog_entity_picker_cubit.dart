import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';

class CatalogEntityPickerState<T> extends Equatable {
  CatalogEntityPickerState({
    List<AppEntityOption<T>> options = const [],
    Set<T> selected = const {},
  }) : options = List.unmodifiable(options),
       selected = Set.unmodifiable(selected);

  final List<AppEntityOption<T>> options;
  final Set<T> selected;

  CatalogEntityPickerState<T> copyWith({
    List<AppEntityOption<T>>? options,
    Set<T>? selected,
  }) => CatalogEntityPickerState<T>(
    options: options ?? this.options,
    selected: selected ?? this.selected,
  );

  @override
  List<Object?> get props => [options, selected];
}

/// Selection state for bounded, feature-owned catalog options.
///
/// This controller deliberately knows nothing about CatalogLookupKind,
/// product lookup endpoints, or option-set persistence.
class CatalogEntityPickerCubit<T>
    extends Cubit<CatalogEntityPickerState<T>> {
  CatalogEntityPickerCubit({
    List<AppEntityOption<T>> options = const [],
    Set<T> selected = const {},
  }) : super(CatalogEntityPickerState<T>(
         options: options,
         selected: selected,
       ));

  void replaceOptions(List<AppEntityOption<T>> options) {
    if (isClosed) return;
    emit(state.copyWith(options: options));
  }

  void setSelected(Set<T> selected) {
    if (isClosed) return;
    emit(state.copyWith(selected: selected));
  }
}
