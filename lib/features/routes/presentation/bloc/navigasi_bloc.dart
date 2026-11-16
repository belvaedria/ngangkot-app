import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/navigasi_repository.dart';
import 'navigasi_event.dart';
import 'navigasi_state.dart';

class NavigasiBloc extends Bloc<NavigasiEvent, NavigasiState> {
  final NavigasiRepository repository;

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
    emit(NavigasiLoading());

    try {
      final response = await repository.cariRute(
        event.request,
      );

      if (response.routes.isEmpty) {
        emit(NavigasiEmpty(response.message));
        return;
      }

      emit(NavigasiSuccess(response));
    } catch (e) {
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
    emit(NavigasiInitial());
  }
}