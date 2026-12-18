import 'package:meta/meta.dart';

import 'estado_sesion_caja.dart';

/// Sesión (turno) de caja. Se abre con un saldo inicial, acumula movimientos y
/// se cierra con un arqueo que compara el saldo contado contra el del sistema.
@immutable
class SesionCaja {
  final String? id;
  final String usuarioAperturaId;
  final String? usuarioCierreId;
  final EstadoSesionCaja estado;
  final double saldoInicial;
  final double? saldoFinalSistema;
  final double? saldoFinalDeclarado;
  final double? diferencia;
  final String? observaciones;
  final DateTime fechaApertura;
  final DateTime? fechaCierre;

  const SesionCaja({
    this.id,
    required this.usuarioAperturaId,
    this.usuarioCierreId,
    this.estado = EstadoSesionCaja.abierta,
    this.saldoInicial = 0,
    this.saldoFinalSistema,
    this.saldoFinalDeclarado,
    this.diferencia,
    this.observaciones,
    required this.fechaApertura,
    this.fechaCierre,
  });

  factory SesionCaja.abrir({
    required String usuarioAperturaId,
    required double saldoInicial,
    String? observaciones,
    DateTime? fechaApertura,
  }) {
    return SesionCaja(
      usuarioAperturaId: usuarioAperturaId,
      saldoInicial: saldoInicial,
      observaciones: observaciones,
      fechaApertura: fechaApertura ?? DateTime.now(),
    );
  }

  bool get abierta => estado == EstadoSesionCaja.abierta;
  bool get cerrada => estado == EstadoSesionCaja.cerrada;

  SesionCaja copyWith({
    String? id,
    String? usuarioCierreId,
    EstadoSesionCaja? estado,
    double? saldoInicial,
    double? saldoFinalSistema,
    double? saldoFinalDeclarado,
    double? diferencia,
    String? observaciones,
    DateTime? fechaCierre,
    bool clearFechaCierre = false,
  }) {
    return SesionCaja(
      id: id ?? this.id,
      usuarioAperturaId: usuarioAperturaId,
      usuarioCierreId: usuarioCierreId ?? this.usuarioCierreId,
      estado: estado ?? this.estado,
      saldoInicial: saldoInicial ?? this.saldoInicial,
      saldoFinalSistema: saldoFinalSistema ?? this.saldoFinalSistema,
      saldoFinalDeclarado: saldoFinalDeclarado ?? this.saldoFinalDeclarado,
      diferencia: diferencia ?? this.diferencia,
      observaciones: observaciones ?? this.observaciones,
      fechaApertura: fechaApertura,
      fechaCierre: clearFechaCierre ? null : (fechaCierre ?? this.fechaCierre),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SesionCaja &&
        other.id == id &&
        other.usuarioAperturaId == usuarioAperturaId &&
        other.usuarioCierreId == usuarioCierreId &&
        other.estado == estado &&
        other.saldoInicial == saldoInicial &&
        other.saldoFinalSistema == saldoFinalSistema &&
        other.saldoFinalDeclarado == saldoFinalDeclarado &&
        other.diferencia == diferencia &&
        other.observaciones == observaciones &&
        other.fechaApertura == fechaApertura &&
        other.fechaCierre == fechaCierre;
  }

  @override
  int get hashCode => Object.hash(
        id,
        usuarioAperturaId,
        usuarioCierreId,
        estado,
        saldoInicial,
        saldoFinalSistema,
        saldoFinalDeclarado,
        diferencia,
        observaciones,
        fechaApertura,
        fechaCierre,
      );

  @override
  String toString() =>
      'SesionCaja(id: $id, estado: $estado, saldoInicial: $saldoInicial, '
      'saldoFinalSistema: $saldoFinalSistema, diferencia: $diferencia)';
}
