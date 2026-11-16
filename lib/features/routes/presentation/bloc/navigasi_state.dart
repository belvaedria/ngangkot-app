import '../../data/models/navigasi_response.dart';

abstract class NavigasiState {}

class NavigasiInitial extends NavigasiState {}

class NavigasiLoading extends NavigasiState {}

class NavigasiSuccess extends NavigasiState {
  final NavigasiResponse response;

  NavigasiSuccess(this.response);
}

class NavigasiEmpty extends NavigasiState {
  final String message;

  NavigasiEmpty(this.message);
}

class NavigasiError extends NavigasiState {
  final String message;

  NavigasiError(this.message);
}