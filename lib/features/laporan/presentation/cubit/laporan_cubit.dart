import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/laporan_repository.dart';
import '../../data/models/laporan_item.dart';
import 'laporan_state.dart';

class LaporanCubit extends Cubit<LaporanState> {
  LaporanCubit({required this.repository}) : super(const LaporanState());

  final LaporanRepository repository;

  Future<void> initialize({required bool isAuthenticated}) async {
    if (state.initialized || state.isLoading) return;

    emit(state.copyWith(isLoading: true, clearErrorMessage: true));

    final savedTab = await repository.loadSavedTab();
    final cachedPublic = await repository.loadCachedPublic();
    final cachedOwn = isAuthenticated
        ? await repository.loadCachedOwn()
        : const OwnReportsResult(
            summary: LaporanSummary(),
            items: [],
            fromApi: false,
          );
    if (isClosed) return;

    emit(
      state.copyWith(
        activeTab: savedTab == 'publik' ? LaporanTab.publik : LaporanTab.saya,
        publicCategories: cachedPublic.categories,
        publicReports: cachedPublic.items,
        ownReports: cachedOwn.items,
        summary: cachedOwn.summary,
        isLoading: false,
        initialized: true,
      ),
    );

    await refresh(isAuthenticated: isAuthenticated);
  }

  Future<void> refresh({required bool isAuthenticated}) async {
    emit(
      state.copyWith(
        isRefreshing: true,
        clearStatusNote: true,
        clearErrorMessage: true,
      ),
    );

    final publicFuture = repository.fetchPublicReports();
    final ownFuture = isAuthenticated
        ? repository.fetchOwnReports()
        : Future.value(
            const OwnReportsResult(
              summary: LaporanSummary(),
              items: [],
              fromApi: false,
            ),
          );

    final publicResult = await publicFuture;
    final ownResult = await ownFuture;
    if (isClosed) return;

    emit(
      state.copyWith(
        publicCategories: publicResult.categories,
        publicReports: publicResult.items,
        ownReports: ownResult.items,
        summary: ownResult.summary,
        isRefreshing: false,
        fromApi: publicResult.fromApi || ownResult.fromApi,
        statusNote: state.activeTab == LaporanTab.publik
            ? publicResult.statusNote
            : (isAuthenticated ? ownResult.statusNote : publicResult.statusNote),
        clearStatusNote:
            (state.activeTab == LaporanTab.publik
                ? publicResult.statusNote
                : (isAuthenticated
                    ? ownResult.statusNote
                    : publicResult.statusNote)) ==
            null,
      ),
    );
  }

  Future<void> selectTab(LaporanTab tab) async {
    emit(state.copyWith(activeTab: tab, clearErrorMessage: true));
    await repository.saveTab(tab == LaporanTab.publik ? 'publik' : 'saya');
  }

  void selectOwnCategory(String? code) {
    if (code == null) {
      emit(state.copyWith(clearSelectedOwnCategory: true));
    } else {
      emit(state.copyWith(selectedOwnCategory: code));
    }
  }

  void selectPublicCategory(String? code) {
    if (code == null) {
      emit(state.copyWith(clearSelectedPublicCategory: true));
    } else {
      emit(state.copyWith(selectedPublicCategory: code));
    }
  }

  Future<void> handleLoggedOut() async {
    await repository.clearOwnCache();
    if (isClosed) return;
    emit(
      state.copyWith(
        ownReports: const [],
        summary: const LaporanSummary(),
        clearSelectedOwnCategory: true,
        clearErrorMessage: true,
      ),
    );
  }

  Future<bool> createLaporan({
    required String judul,
    required String isi,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearErrorMessage: true));
    try {
      await repository.createLaporan(
        judul: judul,
        isi: isi,
        photoBytes: photoBytes,
        photoName: photoName,
      );
      if (isClosed) return false;
      emit(state.copyWith(isSubmitting: false));
      await refresh(isAuthenticated: true);
      return true;
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isSubmitting: false,
            errorMessage: error.toString(),
          ),
        );
      }
      return false;
    }
  }

  Future<bool> updateLaporan({
    required int id,
    required String judul,
    required String isi,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    emit(state.copyWith(isSubmitting: true, clearErrorMessage: true));
    try {
      await repository.updateLaporan(
        id: id,
        judul: judul,
        isi: isi,
        photoBytes: photoBytes,
        photoName: photoName,
      );
      if (isClosed) return false;
      emit(state.copyWith(isSubmitting: false));
      await refresh(isAuthenticated: true);
      return true;
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isSubmitting: false,
            errorMessage: error.toString(),
          ),
        );
      }
      return false;
    }
  }

  Future<bool> deleteLaporan(int id) async {
    emit(state.copyWith(isSubmitting: true, clearErrorMessage: true));
    try {
      await repository.deleteLaporan(id);
      if (isClosed) return false;
      emit(state.copyWith(isSubmitting: false));
      await refresh(isAuthenticated: true);
      return true;
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            isSubmitting: false,
            errorMessage: error.toString(),
          ),
        );
      }
      return false;
    }
  }
}
