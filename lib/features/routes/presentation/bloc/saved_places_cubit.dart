import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/navigation_account.dart';
import '../../data/models/place_prediction.dart';
import '../../data/repositories/navigasi_repository.dart';

class SavedPlacesState {
  const SavedPlacesState({
    this.places = const [],
    this.loading = false,
    this.failed = false,
  });

  final List<SavedPlace> places;
  final bool loading;
  final bool failed;
}

class SavedPlacesCubit extends Cubit<SavedPlacesState> {
  SavedPlacesCubit(this.repository) : super(const SavedPlacesState());

  final NavigasiRepository repository;
  int _version = 0;

  Future<void> refresh() async {
    final version = ++_version;
    final token = repository.currentToken?.call();
    if (token == null) {
      emit(const SavedPlacesState());
      return;
    }
    emit(const SavedPlacesState(loading: true));
    try {
      final places = await repository.savedPlaces(token);
      if (!isClosed && _version == version) {
        emit(SavedPlacesState(places: places));
      }
    } catch (_) {
      if (!isClosed && _version == version) {
        emit(const SavedPlacesState(failed: true));
      }
    }
  }

  Future<void> save(PlaceSelection place) async {
    final token = repository.currentToken?.call();
    if (token == null) throw StateError('Silakan masuk terlebih dahulu.');
    final saved = await repository.savePlace(token, place);
    if (isClosed || token != repository.currentToken?.call()) return;
    if (state.loading || state.failed) return refresh();
    emit(
      SavedPlacesState(
        places: [saved, ...state.places.where((item) => item.id != saved.id)],
      ),
    );
  }

  Future<void> remove(int id) async {
    final token = repository.currentToken?.call();
    if (token == null) throw StateError('Silakan masuk terlebih dahulu.');
    await repository.deletePlace(token, id);
    if (isClosed || token != repository.currentToken?.call()) return;
    emit(
      SavedPlacesState(
        places: state.places.where((item) => item.id != id).toList(),
      ),
    );
  }
}
