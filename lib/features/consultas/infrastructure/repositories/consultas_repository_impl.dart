import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/features/mascotas/domain/repositories/i_mascotas_repository.dart';

import '../../../../core/services/storage_monitor.dart';
import '../../domain/entities/consulta.dart';
import '../../domain/entities/consulta_estado.dart';
import '../../domain/entities/tipo_evento.dart';
import '../../domain/models/attachment_file.dart';
import '../../domain/repositories/i_consultas_repository.dart';

/// Implementación del repositorio de consultas usando Supabase (nube).
class ConsultasRepositoryImpl implements IConsultasRepository {
  final SupabaseClient _supabase;
  final StorageMonitor _storageMonitor;
  final IMascotasRepository _mascotasRepository;

  ConsultasRepositoryImpl(
    this._storageMonitor, {
    required IMascotasRepository mascotasRepository,
    SupabaseClient? supabase,
  })  : _mascotasRepository = mascotasRepository,
        _supabase = supabase ?? Supabase.instance.client;

  @override
  Future<void> create(Consulta consulta) async {
    await _validarMascotaExiste(consulta.mascotaId);
    await _validarAdjuntos(consulta.adjuntos);

    await _supabase.from('historias_clinicas').insert({
      'id': consulta.id,
      'mascota_id': consulta.mascotaId,
      'motivo_consulta': consulta.motivo,
      'diagnostico': consulta.diagnostico,
      'tratamiento': consulta.tratamiento,
      'observaciones': consulta.observaciones,
      'veterinario_id': consulta.veterinarioId ?? consulta.veterinario,
      'veterinario_matricula': consulta.veterinarioMatricula,
      'turno_id': consulta.turnoId,
      'estado': consulta.estado.name,
      'activa': consulta.activa,
      'fecha_alta': consulta.fechaAlta.toIso8601String(),
      'adjuntos': consulta.adjuntos,
      'fecha_atencion': consulta.fechaConsulta.toIso8601String(),
      'sintomas': consulta.sintomas,
      'proxima_cita': consulta.proximaCita?.toIso8601String(),
      'tipo_evento': consulta.tipoEvento.name,
      'nombre_vacuna': consulta.nombreVacuna,
      'lote_vacuna': consulta.loteVacuna,
      'fecha_vencimiento_vacuna':
          consulta.fechaVencimientoVacuna?.toIso8601String(),
      'protocolo_anestesia': consulta.protocoloAnestesia,
      'producto_desparasitante': consulta.productoDesparasitante,
      'fecha_vencimiento_desparasitacion':
          consulta.fechaVencimientoDesparasitacion?.toIso8601String(),
    });
  }

  @override
  Future<Consulta?> getById(String id) async {
    final response = await _supabase
        .from('historias_clinicas')
        .select()
        .eq('id', id)
        .maybeSingle();

    if (response == null) return null;
    return _mapJsonToConsulta(response);
  }

  @override
  Future<List<Consulta>> getByMascotaId(String mascotaId) async {
    final response = await _supabase
        .from('historias_clinicas')
        .select()
        .eq('mascota_id', mascotaId)
        .eq('activa', true)
        .order('fecha_atencion', ascending: false);

    return (response as List)
        .map((json) => _mapJsonToConsulta(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Consulta>> getAllActivas() async {
    final response = await _supabase
        .from('historias_clinicas')
        .select()
        .eq('activa', true)
        .order('fecha_atencion', ascending: true);

    return (response as List)
        .map((json) => _mapJsonToConsulta(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Consulta>> getByRangoFecha(DateTime inicio, DateTime fin) async {
    final response = await _supabase
        .from('historias_clinicas')
        .select()
        .gte('fecha_atencion', inicio.toIso8601String())
        .lt('fecha_atencion', fin.toIso8601String())
        .eq('activa', true)
        .order('fecha_atencion', ascending: true);

    return (response as List)
        .map((json) => _mapJsonToConsulta(json as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> update(Consulta consulta) async {
    await _validarMascotaExiste(consulta.mascotaId);
    await _validarAdjuntos(consulta.adjuntos);

    await _supabase.from('historias_clinicas').update({
      'mascota_id': consulta.mascotaId,
      'veterinario_id': consulta.veterinarioId ?? consulta.veterinario,
      'veterinario_matricula': consulta.veterinarioMatricula,
      'turno_id': consulta.turnoId,
      'fecha_atencion': consulta.fechaConsulta.toIso8601String(),
      'motivo_consulta': consulta.motivo,
      'diagnostico': consulta.diagnostico,
      'tratamiento': consulta.tratamiento,
      'observaciones': consulta.observaciones,
      'estado': consulta.estado.name,
      'activa': consulta.activa,
      'adjuntos': consulta.adjuntos,
      'sintomas': consulta.sintomas,
      'proxima_cita': consulta.proximaCita?.toIso8601String(),
      'tipo_evento': consulta.tipoEvento.name,
      'nombre_vacuna': consulta.nombreVacuna,
      'lote_vacuna': consulta.loteVacuna,
      'fecha_vencimiento_vacuna':
          consulta.fechaVencimientoVacuna?.toIso8601String(),
      'protocolo_anestesia': consulta.protocoloAnestesia,
      'producto_desparasitante': consulta.productoDesparasitante,
      'fecha_vencimiento_desparasitacion':
          consulta.fechaVencimientoDesparasitacion?.toIso8601String(),
    }).eq('id', consulta.id);
  }

  @override
  Future<void> delete(String id) async {
    await _supabase.from('historias_clinicas').update({
      'activa': false,
      'fecha_baja': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  Future<void> _validarMascotaExiste(String mascotaId) async {
    final mascota = await _mascotasRepository.getById(mascotaId);

    if (mascota == null) {
      throw Exception('Mascota no encontrada con ID: $mascotaId');
    }
  }

  Future<void> _validarAdjuntos(List<String> adjuntos) async {
    if (adjuntos.isEmpty) return;

    final attachments = adjuntos
        .map((url) => AttachmentFile.fromUrl(url, uploadedAt: DateTime.now()))
        .toList();

    final storageCheck = await _storageMonitor.canAddFiles(attachments);
    if (!storageCheck.canProceed) {
      throw Exception(storageCheck.message);
    }
  }

  /// Mapea la respuesta JSON de Supabase a la entidad [Consulta].
  Consulta _mapJsonToConsulta(Map<String, dynamic> json) {
    final estadoStr = json['estado'] as String? ?? 'realizada';
    final estadoEnum = ConsultaEstado.values.firstWhere(
      (e) => e.name == estadoStr,
      orElse: () => ConsultaEstado.finalizada,
    );

    return Consulta(
      id: json['id'] as String,
      mascotaId: json['mascota_id'] as String,
      fechaConsulta: DateTime.parse(json['fecha_atencion'] as String),
      motivo: json['motivo_consulta'] as String? ?? '',
      diagnostico: json['diagnostico'] as String?,
      tratamiento: json['tratamiento'] as String?,
      observaciones: json['observaciones'] as String?,
      veterinario: json['veterinario_id'] as String? ?? '',
      veterinarioId: json['veterinario_id'] as String?,
      veterinarioMatricula: json['veterinario_matricula'] as String?,
      turnoId: json['turno_id'] as String?,
      adjuntos: (json['adjuntos'] as List?)?.cast<String>() ?? [],
      sintomas: json['sintomas'] as String?,
      proximaCita: json['proxima_cita'] != null
          ? DateTime.parse(json['proxima_cita'] as String)
          : null,
      estado: estadoEnum,
      activa: json['activa'] as bool? ?? true,
      fechaAlta: json['fecha_alta'] != null
          ? DateTime.parse(json['fecha_alta'] as String)
          : DateTime.now(),
      fechaBaja: json['fecha_baja'] != null
          ? DateTime.parse(json['fecha_baja'] as String)
          : null,
      tipoEvento: TipoEventoExtension.fromJson(json['tipo_evento'] as String?),
      nombreVacuna: json['nombre_vacuna'] as String?,
      loteVacuna: json['lote_vacuna'] as String?,
      fechaVencimientoVacuna: json['fecha_vencimiento_vacuna'] != null
          ? DateTime.parse(json['fecha_vencimiento_vacuna'] as String)
          : null,
      protocoloAnestesia: json['protocolo_anestesia'] as String?,
      productoDesparasitante: json['producto_desparasitante'] as String?,
      fechaVencimientoDesparasitacion:
          json['fecha_vencimiento_desparasitacion'] != null
              ? DateTime.parse(
                  json['fecha_vencimiento_desparasitacion'] as String)
              : null,
    );
  }
}
