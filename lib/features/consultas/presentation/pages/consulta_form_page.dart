import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/presentation/widgets/vete_file_picker.dart';
import 'package:veteproyecto/core/providers/storage_provider.dart';
import 'package:veteproyecto/core/services/pdf_validation_service.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/features/cobros/presentation/pages/cobro_page.dart';
import 'package:veteproyecto/features/cobros/presentation/utils/conceptos_cobro.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/domain/extensions/consulta_status_x.dart';
import 'package:veteproyecto/features/consultas/presentation/extensions/tipo_evento_x.dart';
import 'package:veteproyecto/features/consultas/domain/models/attachment_file.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';
import 'package:veteproyecto/features/usuarios/domain/roles/matriz_permisos.dart';

class ConsultaFormPage extends ConsumerStatefulWidget {
  final String mascotaId;
  final Consulta? existingConsulta;
  final String? turnoId;
  final String? propietarioId;
  final String? veterinarioId;

  const ConsultaFormPage({
    super.key,
    required this.mascotaId,
    this.existingConsulta,
    this.turnoId,
    this.propietarioId,
    this.veterinarioId,
  });

  @override
  ConsumerState<ConsultaFormPage> createState() => _ConsultaFormPageState();
}

class _ConsultaFormPageState extends ConsumerState<ConsultaFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _motivoController;
  late final TextEditingController _sintomasController;
  late final TextEditingController _diagnosticoController;
  late final TextEditingController _tratamientoController;
  late final TextEditingController _observacionesController;
  late final TextEditingController _nombreVacunaController;
  late final TextEditingController _loteVacunaController;
  late final TextEditingController _protocoloAnestesiaController;
  late final TextEditingController _productoDesparasitanteController;

  late ConsultaEstado _estado;
  late TipoEvento _tipoEvento;
  late bool _isEditMode;
  late DateTime _fechaConsulta;
  DateTime? _proximaCita;
  DateTime? _fechaVencimientoVacuna;
  String? _fechaVencimientoVacunaError;
  DateTime? _fechaVencimientoDesparasitacion;
  String? _fechaVencimientoDesparasitacionError;
  List<AttachmentFile> _adjuntos = [];
  String? _veterinarioId;
  String? _veterinarioNombreSeleccionado;
  String? _veterinarioMatricula;
  String? _propietarioId;
  bool _veterinarioInicializado = false;
  bool _turnoAplicado = false;
  bool _turnoMarcadoAtendido = false;

  /// Delega en la matriz única del dominio (REQ-026): UI y persistencia
  /// consumen la misma regla central `ConsultaStatusX`.
  bool get _puedeGestionarAtenciones {
    final rol = ref.watch(usuarioActualProvider)?.rol;
    if (rol == null) return false;
    final permiso = _isEditMode
        ? Permiso.historiaClinicaEditar
        : Permiso.historiaClinicaCrear;
    return MatrizPermisos.puede(rol, permiso);
  }

  bool _isEditable(String fieldName) => _estado.isFieldEditable(fieldName);

  String _formatDate(DateTime date) {
    try {
      return DateFormat('dd MMM yyyy', 'es').format(date);
    } catch (_) {
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    }
  }

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.existingConsulta != null;
    final c = widget.existingConsulta;

    _motivoController = TextEditingController(text: c?.motivo ?? '');
    _sintomasController = TextEditingController(text: c?.sintomas ?? '');
    _diagnosticoController = TextEditingController(text: c?.diagnostico ?? '');
    _tratamientoController = TextEditingController(text: c?.tratamiento ?? '');
    _observacionesController =
        TextEditingController(text: c?.observaciones ?? '');
    _nombreVacunaController =
        TextEditingController(text: c?.nombreVacuna ?? '');
    _loteVacunaController = TextEditingController(text: c?.loteVacuna ?? '');
    _protocoloAnestesiaController =
        TextEditingController(text: c?.protocoloAnestesia ?? '');
    _productoDesparasitanteController =
        TextEditingController(text: c?.productoDesparasitante ?? '');
    final vet = c?.veterinario.trim();
    _veterinarioId = c?.veterinarioId ?? widget.veterinarioId;
    _veterinarioNombreSeleccionado = (vet == null || vet.isEmpty) ? null : vet;
    _veterinarioMatricula = c?.veterinarioMatricula;
    _propietarioId = widget.propietarioId;
    _estado = c?.estado ?? ConsultaEstado.pendiente;
    _tipoEvento = c?.tipoEvento ?? TipoEvento.consultaGeneral;
    _fechaConsulta = c?.fechaConsulta ?? DateTime.now();
    _proximaCita = c?.proximaCita;
    _fechaVencimientoVacuna = c?.fechaVencimientoVacuna;
    _fechaVencimientoDesparasitacion = c?.fechaVencimientoDesparasitacion;
    _adjuntos = (c?.adjuntos ?? const <String>[])
        .map((url) => AttachmentFile.fromUrl(url, uploadedAt: c?.fechaAlta))
        .toList();
  }

  @override
  void dispose() {
    _motivoController.dispose();
    _sintomasController.dispose();
    _diagnosticoController.dispose();
    _tratamientoController.dispose();
    _observacionesController.dispose();
    _nombreVacunaController.dispose();
    _loteVacunaController.dispose();
    _protocoloAnestesiaController.dispose();
    _productoDesparasitanteController.dispose();
    super.dispose();
  }

  String? _validarFechaVencimientoDesparasitacion() {
    if (_tipoEvento != TipoEvento.desparasitacion) return null;
    final fecha = _fechaVencimientoDesparasitacion;
    if (fecha == null) return null;
    return fecha.isAfter(_fechaConsulta)
        ? null
        : 'Debe ser posterior a la fecha de consulta';
  }

  String? _validarFechaVencimientoVacuna() {
    if (_tipoEvento != TipoEvento.vacunacion) return null;
    final fecha = _fechaVencimientoVacuna;
    if (fecha == null) return null;
    return fecha.isAfter(_fechaConsulta)
        ? null
        : 'Debe ser posterior a la fecha de consulta';
  }

  /// Si la consulta se abre desde un turno, precarga el veterinario (UUID de
  /// `usuarios`) y el propietario de la mascota asociados a ese turno.
  void _aplicarDatosDeTurno() {
    final turnoId = widget.turnoId;
    if (turnoId == null || _isEditMode || _turnoAplicado) return;

    final turnoAsync = ref.watch(turnoByIdProvider(turnoId));
    if (turnoAsync.isLoading) return;
    final turno = turnoAsync.valueOrNull;
    if (turno == null) {
      _turnoAplicado = true;
      return;
    }

    final veterinarioAsync =
        ref.watch(veterinarioByIdProvider(turno.veterinarioId));
    final mascotaAsync = ref.watch(mascotaByIdProvider(turno.mascotaId));
    if (veterinarioAsync.isLoading || mascotaAsync.isLoading) return;

    _turnoAplicado = true;
    final veterinario = veterinarioAsync.valueOrNull;
    if (veterinario != null) {
      _veterinarioId = veterinario.usuarioId;
      _veterinarioNombreSeleccionado = veterinario.nombre;
      _veterinarioMatricula = veterinario.matricula;
    }
    _propietarioId = mascotaAsync.valueOrNull?.propietarioId;
  }

  /// Fija el veterinario al usuario autenticado en altas nuevas.
  /// En edición preserva el veterinario original de la consulta.
  void _aplicarVeterinarioActual() {
    if (_veterinarioInicializado) return;

    if (_isEditMode) {
      _veterinarioInicializado = true;
      _veterinarioNombreSeleccionado ??= widget.existingConsulta?.veterinario;
      _veterinarioId ??= widget.existingConsulta?.veterinarioId;
      _veterinarioMatricula ??= widget.existingConsulta?.veterinarioMatricula;
      return;
    }

    if (widget.turnoId != null && !_turnoAplicado) return;

    final sesion = ref.watch(usuarioActualProvider);
    if (sesion == null) return;

    final perfilVet = ref.watch(veterinarioActualProvider).valueOrNull;
    _veterinarioId = sesion.id;
    _veterinarioNombreSeleccionado = sesion.nombre;
    final matricula = perfilVet?.matricula?.trim();
    _veterinarioMatricula =
        (matricula != null && matricula.isNotEmpty) ? matricula : null;
    _veterinarioInicializado = true;
  }

  Future<List<String>> _subirAdjuntosPendientes(String consultaId) async {
    final storage = ref.read(supabaseStorageServiceProvider);
    final urls = <String>[];
    for (final adjunto in _adjuntos) {
      if (adjunto.isPending) {
        urls.add(await storage.subirAdjunto(
          consultaId: consultaId,
          filename: adjunto.filename,
          bytes: adjunto.bytes!,
          contentType: adjunto.contentType,
        ));
      } else {
        urls.add(adjunto.url);
      }
    }
    return urls;
  }

  Future<void> _guardar() async {
    final sesion = ref.read(usuarioActualProvider);
    final rol = sesion?.rol;
    final permiso = _isEditMode
        ? Permiso.historiaClinicaEditar
        : Permiso.historiaClinicaCrear;
    if (rol == null || !MatrizPermisos.puede(rol, permiso)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Solo Veterinario o Administrador puede registrar atenciones.',
            ),
          ),
        );
      }
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final vacunaError = _validarFechaVencimientoVacuna();
    final refuerzoError = _validarFechaVencimientoDesparasitacion();
    if (vacunaError != null || refuerzoError != null) {
      setState(() {
        _fechaVencimientoVacunaError = vacunaError;
        _fechaVencimientoDesparasitacionError = refuerzoError;
      });
      return;
    }

    // Safety gate 1: per-file PDF size limit — defense in depth, mirrors the
    // check already done at pick-time. Delega en la fuente única (REQ-027)
    // y conserva el nombre del archivo en el mensaje.
    for (final file in _adjuntos) {
      if (file.type != AttachmentType.pdf) continue;
      try {
        PdfValidationService.validateSize(file.sizeBytes);
      } on PdfSizeException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${e.message} (Archivo: ${file.filename})'),
            ),
          );
        }
        return;
      }
    }

    final existing = widget.existingConsulta;
    final id = existing?.id ?? const Uuid().v4();

    late List<String> adjuntoUrls;
    try {
      adjuntoUrls = await _subirAdjuntosPendientes(id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorFormatter.toUserMessage(e))),
        );
      }
      return;
    }

    final veterinarioSesion = ref.read(usuarioActualProvider);
    final perfilVet = ref.read(veterinarioActualProvider).valueOrNull;
    final sesionId = veterinarioSesion?.id;
    final sesionNombre = veterinarioSesion?.nombre.trim();
    final sesionMatricula = perfilVet?.matricula?.trim();

    final veterinarioIdFinal = _isEditMode
        ? (existing?.veterinarioId ?? _veterinarioId)
        : (sesionId ?? _veterinarioId);
    final veterinarioNombreFinal = _isEditMode
        ? ((existing?.veterinario.trim().isNotEmpty == true
                ? existing!.veterinario
                : (_veterinarioNombreSeleccionado ?? _veterinarioId ?? ''))
            .trim())
        : ((sesionNombre?.isNotEmpty == true
                ? sesionNombre
                : (_veterinarioNombreSeleccionado ?? _veterinarioId ?? ''))!
            .trim());
    final matriculaFinal = _isEditMode
        ? (existing?.veterinarioMatricula ?? _veterinarioMatricula)
        : (sesionMatricula?.isNotEmpty == true
            ? sesionMatricula
            : (_veterinarioMatricula?.trim().isNotEmpty == true
                ? _veterinarioMatricula!.trim()
                : null));

    final consulta = Consulta(
      id: id,
      mascotaId: widget.mascotaId,
      fechaConsulta: _fechaConsulta,
      motivo: _motivoController.text.trim(),
      sintomas: _sintomasController.text.trim().isEmpty
          ? null
          : _sintomasController.text.trim(),
      diagnostico: _diagnosticoController.text.trim().isEmpty
          ? null
          : _diagnosticoController.text.trim(),
      tratamiento: _tratamientoController.text.trim().isEmpty
          ? null
          : _tratamientoController.text.trim(),
      observaciones: _observacionesController.text.trim().isEmpty
          ? null
          : _observacionesController.text.trim(),
      veterinario: veterinarioNombreFinal,
      veterinarioId: veterinarioIdFinal,
      veterinarioMatricula: matriculaFinal?.trim().isEmpty == true ? null : matriculaFinal?.trim(),
      turnoId: widget.turnoId ?? existing?.turnoId,
      proximaCita: _proximaCita,
      adjuntos: adjuntoUrls,
      estado: _estado,
      activa: true,
      fechaAlta: existing?.fechaAlta ?? DateTime.now(),
      fechaBaja: existing?.fechaBaja,
      tipoEvento: _tipoEvento,
      nombreVacuna: _tipoEvento == TipoEvento.vacunacion &&
              _nombreVacunaController.text.trim().isNotEmpty
          ? _nombreVacunaController.text.trim()
          : null,
      loteVacuna: _tipoEvento == TipoEvento.vacunacion &&
              _loteVacunaController.text.trim().isNotEmpty
          ? _loteVacunaController.text.trim()
          : null,
      fechaVencimientoVacuna:
          _tipoEvento == TipoEvento.vacunacion ? _fechaVencimientoVacuna : null,
      protocoloAnestesia: _tipoEvento == TipoEvento.cirugia &&
              _protocoloAnestesiaController.text.trim().isNotEmpty
          ? _protocoloAnestesiaController.text.trim()
          : null,
      productoDesparasitante: _tipoEvento == TipoEvento.desparasitacion &&
              _productoDesparasitanteController.text.trim().isNotEmpty
          ? _productoDesparasitanteController.text.trim()
          : null,
      fechaVencimientoDesparasitacion: _tipoEvento == TipoEvento.desparasitacion
          ? _fechaVencimientoDesparasitacion
          : null,
    );

    final repository = ref.read(consultasRepositoryProvider);
    try {
      if (_isEditMode) {
        await repository.update(consulta);
      } else {
        await repository.create(consulta);
      }
      ref.invalidate(consultasByMascotaProvider(widget.mascotaId));
      ref.invalidate(consultaDetailProvider(consulta.id));
      invalidateRecordatorios(ref.invalidate);

      final turnoId = widget.turnoId ?? existing?.turnoId;
      if (turnoId != null && !_turnoMarcadoAtendido) {
        try {
          await ref.read(markTurnoAtendidoUseCaseProvider).call(turnoId);
          _turnoMarcadoAtendido = true;
          invalidateTurnosProviders(ref.invalidate, turnoId: turnoId);
        } catch (_) {}

      }
      if (!mounted) return;

      if (_estado == ConsultaEstado.finalizada) {
        final generarCobro = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Consulta finalizada'),
            content: const Text('¿Deseás generar el cobro de la consulta?'),
            actions: [
              TextButton(
                key: const Key('btn_cobro_rechazar'),
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Ahora no'),
              ),
              TextButton(
                key: const Key('btn_cobro_aceptar'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Generar cobro'),
              ),
            ],
          ),
        );
        if (!mounted) return;

        if (generarCobro == true) {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CobroPage(
                mascotaId: consulta.mascotaId,
                consultaId: consulta.id,
                propietarioId: _propietarioId,
                titulo: 'Cobro de consulta',
                conceptosIniciales: conceptosDesdeConsulta(consulta),
              ),
            ),
          );
          if (!mounted) return;
        }
      }

      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorFormatter.toUserMessage(e))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _aplicarDatosDeTurno();
    _aplicarVeterinarioActual();
    final colors = Theme.of(context).extension<VeteColors>()!;

    return Scaffold(
      appBar: VeteAppBar(
        title: _isEditMode ? 'Editar Consulta' : 'Nueva Consulta',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(VeteSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Tooltip(
                      message: 'Campo bloqueado en consultas finalizadas',
                      child: DropdownButtonFormField<TipoEvento>(
                        key: const Key('field_tipo_evento'),
                        initialValue: _tipoEvento,
                        decoration: const InputDecoration(
                          labelText: 'Tipo de Evento',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: TipoEvento.consultaGeneral,
                            child: Text('Consulta General'),
                          ),
                          DropdownMenuItem(
                            value: TipoEvento.vacunacion,
                            child: Text('Vacunación'),
                          ),
                          DropdownMenuItem(
                            value: TipoEvento.cirugia,
                            child: Text('Cirugía'),
                          ),
                          DropdownMenuItem(
                            value: TipoEvento.desparasitacion,
                            child: Text('Desparasitación'),
                          ),
                        ],
                        onChanged: _isEditable('tipoEvento')
                            ? (v) {
                                if (v != null) {
                                  setState(() {
                                    _tipoEvento = v;
                                    // Limpiar campos del tipo anterior para no
                                    // persistir datos de otro tipo (REQ-021)
                                    _nombreVacunaController.clear();
                                    _loteVacunaController.clear();
                                    _protocoloAnestesiaController.clear();
                                    _productoDesparasitanteController.clear();
                                    _fechaVencimientoVacuna = null;
                                    _fechaVencimientoVacunaError = null;
                                    _fechaVencimientoDesparasitacion = null;
                                    _fechaVencimientoDesparasitacionError =
                                        null;
                                  });
                                }
                              }
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: VeteSpacing.md),
                  Container(
                    key: const Key('tipo_evento_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: VeteSpacing.md,
                      vertical: VeteSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: _tipoEvento.color(colors),
                      borderRadius: BorderRadius.circular(VeteRadii.sm),
                    ),
                    child: Text(
                      _tipoEvento.label,
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              if (_tipoEvento == TipoEvento.vacunacion) ...[
                const SizedBox(height: VeteSpacing.lg),
                Tooltip(
                  message: 'Campo bloqueado en consultas finalizadas',
                  child: TextFormField(
                    key: const Key('field_nombre_vacuna'),
                    controller: _nombreVacunaController,
                    enabled: _isEditable('nombreVacuna'),
                    decoration: const InputDecoration(
                      labelText: 'Nombre de Vacuna',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v ?? '').length > 100 ? 'Máximo 100 caracteres' : null,
                  ),
                ),
                const SizedBox(height: VeteSpacing.lg),
                Tooltip(
                  message: 'Campo bloqueado en consultas finalizadas',
                  child: TextFormField(
                    key: const Key('field_lote_vacuna'),
                    controller: _loteVacunaController,
                    enabled: _isEditable('loteVacuna'),
                    decoration: const InputDecoration(
                      labelText: 'Lote de Vacuna',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v ?? '').length > 100 ? 'Máximo 100 caracteres' : null,
                  ),
                ),
                const SizedBox(height: VeteSpacing.lg),
                Tooltip(
                  message: 'Campo bloqueado en consultas finalizadas',
                  child: InkWell(
                    key: const Key('field_fecha_vencimiento_vacuna'),
                    onTap: _isEditable('fechaVencimientoVacuna')
                        ? () async {
                            final firstDate =
                                _fechaConsulta.add(const Duration(days: 1));
                            final initialDate =
                                _fechaVencimientoVacuna != null &&
                                        _fechaVencimientoVacuna!
                                            .isAfter(_fechaConsulta)
                                    ? _fechaVencimientoVacuna!
                                    : firstDate;
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: initialDate,
                              firstDate: firstDate,
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setState(() {
                                _fechaVencimientoVacuna = picked;
                                _fechaVencimientoVacunaError = null;
                              });
                            }
                          }
                        : null,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Fecha de Vencimiento de Vacuna (opcional)',
                        border: const OutlineInputBorder(),
                        enabled: _isEditable('fechaVencimientoVacuna'),
                        errorText: _fechaVencimientoVacunaError,
                        suffixIcon: _fechaVencimientoVacuna != null &&
                                _isEditable('fechaVencimientoVacuna')
                            ? IconButton(
                                key: const Key(
                                    'btn_clear_fecha_vencimiento_vacuna'),
                                icon: const Icon(Icons.clear),
                                onPressed: () => setState(() {
                                  _fechaVencimientoVacuna = null;
                                  _fechaVencimientoVacunaError = null;
                                }),
                              )
                            : null,
                      ),
                      child: Text(
                        _fechaVencimientoVacuna != null
                            ? _formatDate(_fechaVencimientoVacuna!)
                            : 'Sin definir',
                      ),
                    ),
                  ),
                ),
              ],
              if (_tipoEvento == TipoEvento.cirugia) ...[
                const SizedBox(height: VeteSpacing.lg),
                Tooltip(
                  message: 'Campo bloqueado en consultas finalizadas',
                  child: TextFormField(
                    key: const Key('field_protocolo_anestesia'),
                    controller: _protocoloAnestesiaController,
                    enabled: _isEditable('protocoloAnestesia'),
                    decoration: const InputDecoration(
                      labelText: 'Protocolo de Anestesia',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                    validator: (v) =>
                        (v ?? '').length > 500 ? 'Máximo 500 caracteres' : null,
                  ),
                ),
              ],
              if (_tipoEvento == TipoEvento.desparasitacion) ...[
                const SizedBox(height: VeteSpacing.lg),
                Tooltip(
                  message: 'Campo bloqueado en consultas finalizadas',
                  child: TextFormField(
                    key: const Key('field_producto_desparasitante'),
                    controller: _productoDesparasitanteController,
                    enabled: _isEditable('productoDesparasitante'),
                    decoration: const InputDecoration(
                      labelText: 'Producto Desparasitante',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v ?? '').length > 200 ? 'Máximo 200 caracteres' : null,
                  ),
                ),
                const SizedBox(height: VeteSpacing.lg),
                Tooltip(
                  message: 'Campo bloqueado en consultas finalizadas',
                  child: InkWell(
                    key: const Key('field_fecha_vencimiento_desparasitacion'),
                    onTap: _isEditable('fechaVencimientoDesparasitacion')
                        ? () async {
                            final firstDate =
                                _fechaConsulta.add(const Duration(days: 1));
                            final initialDate =
                                _fechaVencimientoDesparasitacion != null &&
                                        _fechaVencimientoDesparasitacion!
                                            .isAfter(_fechaConsulta)
                                    ? _fechaVencimientoDesparasitacion!
                                    : firstDate;
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: initialDate,
                              firstDate: firstDate,
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setState(() {
                                _fechaVencimientoDesparasitacion = picked;
                                _fechaVencimientoDesparasitacionError = null;
                              });
                            }
                          }
                        : null,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText:
                            'Fecha de Vencimiento de Desparasitación (opcional)',
                        border: const OutlineInputBorder(),
                        enabled: _isEditable('fechaVencimientoDesparasitacion'),
                        errorText: _fechaVencimientoDesparasitacionError,
                        suffixIcon: _fechaVencimientoDesparasitacion != null &&
                                _isEditable('fechaVencimientoDesparasitacion')
                            ? IconButton(
                                key: const Key(
                                    'btn_clear_fecha_vencimiento_desparasitacion'),
                                icon: const Icon(Icons.clear),
                                onPressed: () => setState(() {
                                  _fechaVencimientoDesparasitacion = null;
                                  _fechaVencimientoDesparasitacionError = null;
                                }),
                              )
                            : null,
                      ),
                      child: Text(
                        _fechaVencimientoDesparasitacion != null
                            ? _formatDate(_fechaVencimientoDesparasitacion!)
                            : 'Sin definir',
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: VeteSpacing.lg),
              TextFormField(
                key: const Key('field_motivo'),
                controller: _motivoController,
                decoration: const InputDecoration(
                  labelText: 'Motivo *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final trimmed = (v ?? '').trim();
                  if (trimmed.isEmpty) return 'El motivo es requerido';
                  if (trimmed.length < 3) return 'Mínimo 3 caracteres';
                  if (trimmed.length > 200) return 'Máximo 200 caracteres';
                  return null;
                },
              ),
              const SizedBox(height: VeteSpacing.lg),
              Tooltip(
                message: 'Campo bloqueado en consultas finalizadas',
                child: InkWell(
                  key: const Key('field_fecha_consulta'),
                  onTap: _isEditable('fechaConsulta')
                      ? () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _fechaConsulta,
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setState(() {
                              _fechaConsulta = picked;
                              _fechaVencimientoVacunaError =
                                  _fechaVencimientoVacuna != null &&
                                          !_fechaVencimientoVacuna!
                                              .isAfter(picked)
                                      ? 'Debe ser posterior a la fecha de consulta'
                                      : null;
                              if (_fechaVencimientoDesparasitacion != null &&
                                  !_fechaVencimientoDesparasitacion!
                                      .isAfter(picked)) {
                                _fechaVencimientoDesparasitacionError =
                                    'Debe ser posterior a la fecha de consulta';
                              } else {
                                _fechaVencimientoDesparasitacionError = null;
                              }
                            });
                          }
                        }
                      : null,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Fecha de Consulta',
                      border: const OutlineInputBorder(),
                      enabled: _isEditable('fechaConsulta'),
                    ),
                    child: Text(_formatDate(_fechaConsulta)),
                  ),
                ),
              ),
              const SizedBox(height: VeteSpacing.lg),
              Tooltip(
                message: _isEditMode
                    ? 'El veterinario original se conserva en la consulta'
                    : 'Se asigna automáticamente el veterinario autenticado',
                child: Builder(
                  builder: (context) {
                    final sesion = ref.watch(usuarioActualProvider);
                    final nombre = _veterinarioNombreSeleccionado?.trim();
                    final fallbackNombre = _isEditMode
                        ? (widget.existingConsulta?.veterinario.trim() ?? '')
                        : (sesion?.nombre.trim() ?? '');
                    final value = (nombre != null && nombre.isNotEmpty)
                        ? nombre
                        : fallbackNombre;

                    return DropdownButtonFormField<String>(
                      key: const Key('field_veterinario'),
                      initialValue: value.isEmpty ? null : value,
                      decoration: const InputDecoration(
                        labelText: 'Veterinario *',
                        border: OutlineInputBorder(),
                      ),
                      items: value.isEmpty
                          ? const []
                          : [
                              DropdownMenuItem<String>(
                                value: value,
                                child: Text(value),
                              ),
                            ],
                      onChanged: null,
                      validator: (v) {
                        final trimmed = (v ?? '').trim();
                        if (trimmed.isEmpty) {
                          return 'El veterinario es requerido';
                        }
                        return null;
                      },
                    );
                  },
                ),
              ),
              if (_propietarioId != null) ...[
                const SizedBox(height: VeteSpacing.lg),
                ref.watch(getPropietarioByIdProvider(_propietarioId!)).when(
                      loading: () => const InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Propietario',
                          border: OutlineInputBorder(),
                        ),
                        child: LinearProgressIndicator(),
                      ),
                      error: (_, __) => InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Propietario',
                          border: OutlineInputBorder(),
                          helperText: 'No se pudo cargar el propietario',
                        ),
                        child: Text(_propietarioId!),
                      ),
                      data: (propietario) => InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Propietario',
                          border: OutlineInputBorder(),
                        ),
                        child: Text(
                          propietario == null
                              ? _propietarioId!
                              : '${propietario.nombre} ${propietario.apellido}'
                                  .trim(),
                        ),
                      ),
                    ),
              ],
              const SizedBox(height: VeteSpacing.lg),
              Tooltip(
                message: 'Campo bloqueado en consultas finalizadas',
                child: TextFormField(
                  key: const Key('field_sintomas'),
                  controller: _sintomasController,
                  enabled: _isEditable('sintomas'),
                  decoration: const InputDecoration(
                    labelText: 'Síntomas',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (v) =>
                      (v ?? '').length > 500 ? 'Máximo 500 caracteres' : null,
                ),
              ),
              const SizedBox(height: VeteSpacing.lg),
              Tooltip(
                message: 'Campo bloqueado en consultas finalizadas',
                child: TextFormField(
                  key: const Key('field_diagnostico'),
                  controller: _diagnosticoController,
                  enabled: _isEditable('diagnostico'),
                  decoration: const InputDecoration(
                    labelText: 'Diagnóstico',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (v) =>
                      (v ?? '').length > 500 ? 'Máximo 500 caracteres' : null,
                ),
              ),
              const SizedBox(height: VeteSpacing.lg),
              Tooltip(
                message: 'Campo bloqueado en consultas finalizadas',
                child: TextFormField(
                  key: const Key('field_tratamiento'),
                  controller: _tratamientoController,
                  enabled: _isEditable('tratamiento'),
                  decoration: const InputDecoration(
                    labelText: 'Tratamiento',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (v) =>
                      (v ?? '').length > 1000 ? 'Máximo 1000 caracteres' : null,
                ),
              ),
              const SizedBox(height: VeteSpacing.lg),
              TextFormField(
                key: const Key('field_observaciones'),
                controller: _observacionesController,
                enabled: _isEditable('observaciones'),
                decoration: const InputDecoration(
                  labelText: 'Observaciones',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                validator: (v) =>
                    (v ?? '').length > 1000 ? 'Máximo 1000 caracteres' : null,
              ),
              const SizedBox(height: VeteSpacing.lg),
              InkWell(
                key: const Key('field_proxima_cita'),
                onTap: _isEditable('proximaCita')
                    ? () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _proximaCita ?? DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setState(() => _proximaCita = picked);
                        }
                      }
                    : null,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Próxima Cita (opcional)',
                    border: const OutlineInputBorder(),
                    enabled: _isEditable('proximaCita'),
                    suffixIcon:
                        _proximaCita != null && _isEditable('proximaCita')
                            ? IconButton(
                                key: const Key('btn_clear_proxima_cita'),
                                icon: const Icon(Icons.clear),
                                onPressed: () =>
                                    setState(() => _proximaCita = null),
                              )
                            : null,
                  ),
                  child: Text(
                    _proximaCita != null
                        ? _formatDate(_proximaCita!)
                        : 'Sin definir',
                  ),
                ),
              ),
              const SizedBox(height: VeteSpacing.lg),
              VeteFilePicker(
                initialFiles: _adjuntos,
                maxFiles: 5,
                enabled: _isEditable('adjuntos'),
                onFilesChanged: (files) => setState(() => _adjuntos = files),
              ),
              const SizedBox(height: VeteSpacing.lg),
              DropdownButtonFormField<ConsultaEstado>(
                key: const Key('field_estado'),
                initialValue: _estado,
                decoration: const InputDecoration(
                  labelText: 'Estado',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: ConsultaEstado.pendiente,
                    child: Text('Pendiente'),
                  ),
                  DropdownMenuItem(
                    value: ConsultaEstado.enCurso,
                    child: Text('En Curso'),
                  ),
                  DropdownMenuItem(
                    value: ConsultaEstado.finalizada,
                    child: Text('Finalizada'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _estado = v);
                },
              ),
              const SizedBox(height: VeteSpacing.xl),
              if (_puedeGestionarAtenciones)
                ElevatedButton(
                  key: const Key('btn_guardar'),
                  onPressed: _guardar,
                  child: const Text('Guardar'),
                )
              else
                const Text(
                  'Solo lectura: tu rol no puede registrar ni editar atenciones.',
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: VeteSpacing.md),
              OutlinedButton(
                key: const Key('btn_cancelar'),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
