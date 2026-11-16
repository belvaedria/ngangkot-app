import '../../data/models/navigasi_request.dart';

abstract class NavigasiEvent {}

class CariRuteRequested extends NavigasiEvent {
  final NavigasiRequest request;

  CariRuteRequested(this.request);
}

class ResetNavigasiRequested extends NavigasiEvent {}