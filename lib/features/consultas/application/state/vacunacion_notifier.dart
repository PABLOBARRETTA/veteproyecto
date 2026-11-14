import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/models/dosis_vacuna.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/construir_carnet_vacunacion_usecase.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';

/// Estado del carnet de vacunación de una mascota (REQ-040).
///
/// El notifier es UI state puro: recibe las consultas observadas y la ventana
/// de anticipación configurada, y recalcula el carnet con la regla pura de
/// dominio compartida con los recordatorios (REQ-041/042).
class VacunacionNotifier extends StateNotifier<CarnetVacunacion> {
  VacunacionNotifier({
    List<Consulta> initialConsultas = const [],
    int diasAnticipacion =
        ConfiguracionRecordatorios.anticipacionSanitariasDiasDefault,
    DateTime? now,
    ConstruirCarnetVacunacionUseCase construirCarnet =
        const ConstruirCarnetVacunacionUseCase(),
  })  : _consultas = initialConsultas,
        _diasAnticipacion = diasAnticipacion,
        _now = now,
        _construirCarnet = construirCarnet,
        super(const CarnetVacunacion()) {
    _recalcular();
  }

  List<Consulta> _consultas;
  int _diasAnticipacion;
  DateTime? _now;
  final ConstruirCarnetVacunacionUseCase _construirCarnet;

  /// Ventana de anticipación usada para clasificar las dosis.
  int get diasAnticipacion => _diasAnticipacion;

  /// Reemplaza las consultas de la mascota y recalcula el carnet.
  void updateConsultas(List<Consulta> consultas) {
    _consultas = consultas;
    _recalcular();
  }

  /// Actualiza la ventana de anticipación sanitaria configurada.
  void updateDiasAnticipacion(int dias) {
    if (dias == _diasAnticipacion) return;
    _diasAnticipacion = dias;
    _recalcular();
  }

  /// Fija el instante de referencia; null vuelve a `DateTime.now()`.
  void updateNow(DateTime? now) {
    _now = now;
    _recalcular();
  }

  void _recalcular() {
    state = _construirCarnet.call(
      consultas: _consultas,
      now: _now ?? DateTime.now(),
      diasAnticipacion: _diasAnticipacion,
    );
  }
}
