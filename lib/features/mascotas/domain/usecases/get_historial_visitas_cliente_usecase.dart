import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/repositories/i_consultas_repository.dart';
import 'package:veteproyecto/features/mascotas/domain/models/visita_cliente.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/domain/repositories/i_turnos_repository.dart';

class GetHistorialVisitasClienteUseCase {
  final IMascotasRepository _mascotasRepository;
  final ITurnosRepository _turnosRepository;
  final IConsultasRepository _consultasRepository;

  const GetHistorialVisitasClienteUseCase(
    this._mascotasRepository,
    this._turnosRepository,
    this._consultasRepository,
  );

  Future<List<VisitaCliente>> call(String propietarioId) async {
    final mascotas =
        await _mascotasRepository.getByPropietarioId(propietarioId);
    final visitas = <String, VisitaCliente>{};

    for (final mascota in mascotas) {
      final turnos =
          await _turnosRepository.getTurnosByMascotaId(mascota.id);
      for (final turno in turnos) {
        final visita = _desdeTurno(turno, mascota.nombre);
        visitas.putIfAbsent(_clave(visita), () => visita);
      }

      final consultas =
          await _consultasRepository.getByMascotaId(mascota.id);
      for (final consulta in consultas) {
        if (!consulta.activa) continue;
        final visita = _desdeConsulta(consulta, mascota.nombre);
        visitas.putIfAbsent(_clave(visita), () => visita);
      }
    }

    return visitas.values.toList()..sort(_comparar);
  }

  VisitaCliente _desdeTurno(Turno turno, String mascotaNombre) {
    return VisitaCliente(
      id: turno.id,
      tipo: TipoVisitaCliente.turno,
      fecha: turno.fechaHoraInicio,
      mascotaId: turno.mascotaId,
      mascotaNombre: mascotaNombre,
      titulo: turno.motivo,
      estado: turno.estado.label,
      referenciaId: turno.id,
    );
  }

  VisitaCliente _desdeConsulta(Consulta consulta, String mascotaNombre) {
    return VisitaCliente(
      id: consulta.id,
      tipo: TipoVisitaCliente.consulta,
      fecha: consulta.fechaConsulta,
      mascotaId: consulta.mascotaId,
      mascotaNombre: mascotaNombre,
      titulo: _tituloConsulta(consulta),
      estado: consulta.estado.label,
      referenciaId: consulta.id,
    );
  }

  String _tituloConsulta(Consulta consulta) {
    if (consulta.tipoEvento == TipoEvento.vacunacion) {
      final nombre = consulta.nombreVacuna?.trim();
      if (nombre != null && nombre.isNotEmpty) return nombre;
    }
    return consulta.motivo;
  }

  String _clave(VisitaCliente visita) =>
      '${visita.tipo.name}:${visita.id}';

  int _comparar(VisitaCliente a, VisitaCliente b) {
    final porFecha = b.fecha.compareTo(a.fecha);
    if (porFecha != 0) return porFecha;
    final porTipo = a.tipo.name.compareTo(b.tipo.name);
    if (porTipo != 0) return porTipo;
    return a.id.compareTo(b.id);
  }
}
