import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/navigasi_repository.dart';
import 'navigasi_event.dart';
import 'navigasi_state.dart';

class NavigasiBloc extends Bloc<NavigasiEvent, NavigasiState> {
  final NavigasiRepository repository;
  int _requestVersion = 0;

  NavigasiBloc({
    required this.repository,
  }) : super(NavigasiInitial()) {
    on<CariRuteRequested>(_onCariRute);
    on<ResetNavigasiRequested>(_onReset);
  }

  Future<void> _onCariRute(
    CariRuteRequested event,
    Emitter<NavigasiState> emit,
  ) async {
    final version = ++_requestVersion;
    emit(NavigasiLoading());

    try {
      final response = await repository.cariRute(
        event.request,
      );

      if (version != _requestVersion || emit.isDone) return;

      if (response.routes.isEmpty) {
        emit(NavigasiEmpty(response.message));
        return;
      }

      emit(NavigasiSuccess(response));
    } catch (e) {
      if (version != _requestVersion || emit.isDone) return;
      emit(
        NavigasiError(
          e.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  void _onReset(
    ResetNavigasiRequested event,
    Emitter<NavigasiState> emit,
  ) {
    _requestVersion++;
    emit(NavigasiInitial());
  }
}