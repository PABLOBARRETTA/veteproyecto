import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/core/ui/widgets/vete_chip.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno.dart';
import 'package:veteproyecto/features/turnos/domain/entities/turno_estado.dart';
import 'package:veteproyecto/features/turnos/presentation/helpers/agenda_grouping.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/lista_espera_list_page.dart';
import 'package:veteproyecto/features/turnos/presentation/pages/turno_form_page.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/lista_espera_panel.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/veterinario_dropdown.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/rol_usuario.dart';

/// Vista activa de la agenda (04-design.md §9, REQ-008).
enum AgendaVista { diario, semanal, mensual }

typedef _Rango = ({DateTime inicio, DateTime fin});

/// Página de agenda con vistas diaria/semanal/mensual (T4.3.1/T4.3.2).
///
/// El estado de vista es local (no se agrega un provider nuevo, instrucción
/// explícita del pedido): cada vista calcula su propio rango y lo consulta
/// vía [turnosByRangoFechaProvider], por lo que cambiar de vista SÍ dispara
/// una nueva consulta (parámetro de family distinto) — ver aclaración en
/// 06-apply-progress.md §28.
class AgendaPage extends ConsumerStatefulWidget {
  const AgendaPage({super.key});

  @override
  ConsumerState<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends ConsumerState<AgendaPage> {
  AgendaVista _vista = AgendaVista.diario;
  bool _filtroVeterinarioInicialAplicado = false;

  _Rango _rangoPara(AgendaVista vista, DateTime fecha) => switch (vista) {
        AgendaVista.diario => (
            inicio: DateTime(fecha.year, fecha.month, fecha.day),
            fin: DateTime(fecha.year, fecha.month, fecha.day + 1),
          ),
        AgendaVista.semanal => _rangoSemanal(fecha),
        AgendaVista.mensual => (
            inicio: DateTime(fecha.year, fecha.month, 1),
            fin: DateTime(fecha.year, fecha.month + 1, 1),
          ),
      };

  _Rango _rangoSemanal(DateTime fecha) {
    final lunes = fecha.subtract(Duration(days: fecha.weekday - 1));
    final inicio = DateTime(lunes.year, lunes.month, lunes.day);
    return (inicio: inicio, fin: inicio.add(const Duration(days: 7)));
  }

  void _navegar(int delta) {
    final fecha = ref.read(selectedDateProvider);
    final nueva = switch (_vista) {
      AgendaVista.diario => fecha.add(Duration(days: delta)),
      AgendaVista.semanal => fecha.add(Duration(days: 7 * delta)),
      AgendaVista.mensual =>
        DateTime(fecha.year, fecha.month + delta, fecha.day),
    };
    ref.read(selectedDateProvider.notifier).state = nueva;
  }

  String _formatPeriodo(DateTime fecha) {
    try {
      return switch (_vista) {
        AgendaVista.diario => DateFormat('dd MMM yyyy', 'es').format(fecha),
        AgendaVista.semanal => _formatRangoSemanal(fecha),
        AgendaVista.mensual => DateFormat('MMMM yyyy', 'es').format(fecha),
      };
    } catch (_) {
      return fecha.toString();
    }
  }

  String _formatRangoSemanal(DateTime fecha) {
    final rango = _rangoSemanal(fecha);
    final ultimoDia = rango.fin.subtract(const Duration(days: 1));
    final formatoCorto = DateFormat('dd MMM', 'es');
    return '${formatoCorto.format(rango.inicio)} - ${formatoCorto.format(ultimoDia)}';
  }

  // Fallback sin locale si 'es' no está inicializado (mismo patrón que date_picker_field.dart).
  String _formatDiaCorto(DateTime dia) {
    try {
      return DateFormat('EEE dd', 'es').format(dia);
    } catch (_) {
      return '${dia.day.toString().padLeft(2, '0')}/${dia.month.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _abrirNuevoTurno(_Rango rango) async {
    final resultado = await Navigator.of(context).push<Turno>(
      MaterialPageRoute(builder: (_) => const TurnoFormPage()),
    );
    if (resultado != null) {
      ref.invalidate(turnosByRangoFechaProvider(rango));
    }
  }

  Future<void> _abrirListaEspera() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ListaEsperaListPage()),
    );
    ref.invalidate(listaEsperaCandidatosProvider);
  }

  void _irAVistaDiaria(DateTime dia) {
    ref.read(selectedDateProvider.notifier).state = dia;
    setState(() => _vista = AgendaVista.diario);
  }

  /// Cableado cancelación → propuesta (04-design.md §6.3/§9, REQ-003/REQ-006):
  /// invoca el caso de uso y publica la `PromocionPropuesta` resultante en
  /// `promocionPropuestaProvider`, que `ListaEsperaPanel` consume. No promueve
  /// a nadie: la confirmación sigue siendo explícita del operador (REQ-007).
  Future<void> _cancelarTurno(Turno turno) async {
    try {
      await ref.read(cancelTurnoUseCaseProvider).call(turno.id);
      ref.invalidate(promocionesDisponiblesProvider);
      ref.invalidate(turnosByRangoFechaProvider);
      invalidateRecordatorios(ref.invalidate);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo cancelar el turno: $e')),
      );
    }
  }

  Future<void> _marcarAusente(Turno turno) async {
    try {
      await ref.read(markTurnoAusenteUseCaseProvider).call(turno.id);
      ref.invalidate(promocionesDisponiblesProvider);
      ref.invalidate(turnosByRangoFechaProvider);
      invalidateRecordatorios(ref.invalidate);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo marcar el turno como ausente: $e')),
      );
    }
  }

  /// Inicia la atención de un turno: confirma automáticamente si estaba
  /// `pendiente` y navega a la nueva consulta pasando `turnoId`, `mascotaId`,
  /// `propietarioId` y `veterinarioId` como parámetros.
  Future<void> _iniciarAtencion(Turno turno) async {
    try {
      if (turno.estado == TurnoEstado.pendiente) {
        await ref.read(confirmTurnoUseCaseProvider).call(turno.id);
        invalidateTurnosProviders(ref.invalidate, turnoId: turno.id);
        invalidateRecordatorios(ref.invalidate);
      }
      if (!mounted) return;

      final mascota =
          ref.read(mascotaByIdProvider(turno.mascotaId)).valueOrNull;
      final veterinario =
          ref.read(veterinarioByIdProvider(turno.veterinarioId)).valueOrNull;
      final queryParameters = <String, String>{
        'turnoId': turno.id,
        if (mascota != null) 'propietarioId': mascota.propietarioId,
        if (veterinario?.usuarioId != null)
          'veterinarioId': veterinario!.usuarioId!,
      };
      final uri =
          Uri(path: '/consultas/nueva', queryParameters: queryParameters);
      context.push(uri.toString(), extra: turno.mascotaId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo iniciar la atención: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(veterinarioActualProvider, (_, next) {
      final usuario = ref.read(usuarioActualProvider);
      if (usuario?.rol != RolUsuario.veterinario) return;
      final veterinario = next.valueOrNull;
      if (veterinario == null || _filtroVeterinarioInicialAplicado) return;
      _filtroVeterinarioInicialAplicado = true;
      ref.read(selectedVeterinarioIdProvider.notifier).state = veterinario.id;
    });

    final usuario = ref.watch(usuarioActualProvider);
    final veterinarioActual = ref.watch(veterinarioActualProvider);
    final esVeterinario = usuario?.rol == RolUsuario.veterinario;
    final mostrarBannerPerfilNoVinculado = esVeterinario &&
        veterinarioActual.hasValue &&
        veterinarioActual.value == null;
    final fecha = ref.watch(selectedDateProvider);
    final veterinarioId = esVeterinario
        ? (veterinarioActual.valueOrNull?.id ??
            ref.watch(selectedVeterinarioIdProvider))
        : ref.watch(selectedVeterinarioIdProvider);
    final rango = _rangoPara(_vista, fecha);
    final turnosAsync = ref.watch(turnosByRangoFechaProvider(rango));
    final candidatosEspera =
        ref.watch(listaEsperaCandidatosProvider).valueOrNull;
    final esperandoCount = candidatosEspera?.length ?? 0;
    final hayPacientesEnEspera = esVeterinario &&
        (candidatosEspera?.any(
              (c) =>
                  c.veterinarioId == null || c.veterinarioId == veterinarioId,
            ) ??
            false);
    final puedeCrearTurno = !hayPacientesEnEspera;
    final puedeGestionarVeterinarios =
        ref.watch(puedeProvider(Permiso.veterinariosVer));

    return Scaffold(
      appBar: VeteAppBar(
        title: 'Agenda',
        actions: [
          Badge.count(
            key: const Key('badge_lista_espera'),
            count: esperandoCount,
            isLabelVisible: esperandoCount > 0,
            child: IconButton(
              key: const Key('btn_agregar_lista_espera'),
              tooltip: 'Lista de espera',
              icon: const Icon(Icons.hourglass_empty),
              onPressed: _abrirListaEspera,
            ),
          ),
          if (puedeGestionarVeterinarios)
            IconButton(
              key: const Key('btn_veterinarios'),
              tooltip: 'Veterinarios',
              icon: const Icon(Icons.medical_information_outlined),
              onPressed: () => context.push('/agenda/veterinarios'),
            ),
        ],
      ),
      body: Column(
        children: [
          if (mostrarBannerPerfilNoVinculado)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                VeteSpacing.md,
                VeteSpacing.md,
                VeteSpacing.md,
                0,
              ),
              child: MaterialBanner(
                key: const Key('banner_perfil_vet_no_vinculado'),
                backgroundColor:
                    Theme.of(context).colorScheme.secondaryContainer,
                content: const Text(
                  'Tu usuario de veterinario no está vinculado a un perfil profesional todavía. Por ahora vas a ver los turnos de todos los profesionales.',
                ),
                leading: const Icon(Icons.info_outline),
                actions: const [SizedBox.shrink()],
              ),
            ),
          if (hayPacientesEnEspera)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                VeteSpacing.md,
                VeteSpacing.md,
                VeteSpacing.md,
                0,
              ),
              child: MaterialBanner(
                key: const Key('banner_lista_espera_vet'),
                backgroundColor:
                    Theme.of(context).colorScheme.secondaryContainer,
                content: const Text(
                  'Hay pacientes en lista de espera. Atendelos antes de cargar nuevos turnos.',
                ),
                leading: const Icon(Icons.hourglass_empty),
                actions: [
                  TextButton(
                    key: const Key('btn_ver_lista_espera_banner'),
                    onPressed: _abrirListaEspera,
                    child: const Text('Ver lista'),
                  ),
                ],
              ),
            ),
          _buildCabecera(fecha),
          const ListaEsperaPanel(),
          Expanded(
            child: turnosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Text('Error al cargar turnos: $error'),
              ),
              data: (turnos) {
                final filtrados = veterinarioId == null
                    ? turnos
                    : turnos
                        .where((t) => t.veterinarioId == veterinarioId)
                        .toList();
                return switch (_vista) {
                  AgendaVista.diario => _buildVistaDiaria(
                      fecha,
                      filtrados,
                      rango,
                      puedeCrearTurno: puedeCrearTurno,
                    ),
                  AgendaVista.semanal => _buildVistaSemanal(rango, filtrados),
                  AgendaVista.mensual => _buildVistaMensual(fecha, filtrados),
                };
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('fab_nuevo_turno'),
        onPressed: puedeCrearTurno ? () => _abrirNuevoTurno(rango) : null,
        tooltip: puedeCrearTurno ? 'Nuevo turno' : 'Hay pacientes en espera',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildCabecera(DateTime fecha) {
    final esVeterinario =
        ref.watch(usuarioActualProvider)?.rol == RolUsuario.veterinario;
    return Padding(
      padding: const EdgeInsets.all(VeteSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('btn_periodo_anterior'),
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _navegar(-1),
              ),
              Expanded(
                child: Text(
                  _formatPeriodo(fecha),
                  key: const Key('texto_periodo_activo'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                key: const Key('btn_periodo_siguiente'),
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _navegar(1),
              ),
            ],
          ),
          const SizedBox(height: VeteSpacing.sm),
          SegmentedButton<AgendaVista>(
            key: const Key('selector_vista'),
            segments: const [
              ButtonSegment(value: AgendaVista.diario, label: Text('Diario')),
              ButtonSegment(value: AgendaVista.semanal, label: Text('Semanal')),
              ButtonSegment(value: AgendaVista.mensual, label: Text('Mensual')),
            ],
            selected: {_vista},
            onSelectionChanged: (seleccion) =>
                setState(() => _vista = seleccion.first),
          ),
          if (!esVeterinario) ...[
            const SizedBox(height: VeteSpacing.sm),
            VeterinarioDropdown(
              value: ref.watch(selectedVeterinarioIdProvider),
              onChanged: (v) =>
                  ref.read(selectedVeterinarioIdProvider.notifier).state = v,
            ),
          ],
        ],
      ),
    );
  }

  static const int _horaInicioComercial = 7;
  static const int _horaFinComercial = 21;

  Widget _buildVistaDiaria(
    DateTime fecha,
    List<Turno> turnos,
    _Rango rango, {
    required bool puedeCrearTurno,
  }) {
    final grupos = groupTurnosByHora(fecha, turnos);
    final horas = List<int>.generate(
      _horaFinComercial - _horaInicioComercial + 1,
      (index) => _horaInicioComercial + index,
    );
    return ListView.builder(
      key: const Key('lista_vista_diaria'),
      itemCount: horas.length,
      itemBuilder: (context, index) {
        final hora = horas[index];
        final turnosHora = grupos[hora] ?? const <Turno>[];
        return ListTile(
          key: Key('franja_hora_$hora'),
          title: Text('${hora.toString().padLeft(2, '0')}:00'),
          subtitle: turnosHora.isEmpty
              ? const Text('Sin turnos')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: turnosHora.map((t) => _buildTurnoCard(t)).toList(),
                ),
          onTap: turnosHora.isEmpty && puedeCrearTurno
              ? () => _abrirNuevoTurno(rango)
              : null,
        );
      },
    );
  }

  Widget _buildVistaSemanal(_Rango rango, List<Turno> turnos) {
    final grupos = groupTurnosByDia(turnos);
    final dias = List.generate(7, (i) => rango.inicio.add(Duration(days: i)));
    return SingleChildScrollView(
      key: const Key('vista_semanal'),
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: dias.map((dia) {
          final turnosDia =
              grupos[DateTime(dia.year, dia.month, dia.day)] ?? const <Turno>[];
          return SizedBox(
            key: Key('columna_dia_${dia.year}-${dia.month}-${dia.day}'),
            width: 140,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(VeteSpacing.sm),
                  child: Text(_formatDiaCorto(dia)),
                ),
                ...turnosDia.map((t) => _buildTurnoCard(t)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildVistaMensual(DateTime fecha, List<Turno> turnos) {
    final grupos = groupTurnosByDia(turnos);
    final diasEnMes = DateTime(fecha.year, fecha.month + 1, 0).day;
    return GridView.builder(
      key: const Key('grid_vista_mensual'),
      padding: const EdgeInsets.all(VeteSpacing.md),
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
      itemCount: diasEnMes,
      itemBuilder: (context, index) {
        final dia = DateTime(fecha.year, fecha.month, index + 1);
        final turnosDia = grupos[dia] ?? const <Turno>[];
        return InkWell(
          key: Key('celda_dia_${dia.day}'),
          onTap: () => _irAVistaDiaria(dia),
          child: Card(
            child: Stack(
              children: [
                Center(child: Text('${dia.day}')),
                if (turnosDia.isNotEmpty)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: CircleAvatar(
                      radius: 10,
                      child: Text(
                        '${turnosDia.length}',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTurnoCard(Turno turno) {
    return _TurnoCard(
      turno: turno,
      onIniciarAtencion: () => _iniciarAtencion(turno),
      onCancelar: () => _cancelarTurno(turno),
      onMarcarAusente: () => _marcarAusente(turno),
    );
  }
}

/// Card de turno enriquecida (REQ-006): observa la mascota y el veterinario
/// para mostrar sus nombres (fallback al id mientras cargan o si no existen),
/// muestra el chip de estado y conserva las acciones cancelar/ausente.
class _TurnoCard extends ConsumerWidget {
  const _TurnoCard({
    required this.turno,
    required this.onIniciarAtencion,
    required this.onCancelar,
    required this.onMarcarAusente,
  });

  final Turno turno;
  final VoidCallback onIniciarAtencion;
  final VoidCallback onCancelar;
  final VoidCallback onMarcarAusente;

  ChipType _chipType(TurnoEstado estado) => switch (estado) {
        TurnoEstado.pendiente => ChipType.warning,
        TurnoEstado.confirmado => ChipType.info,
        TurnoEstado.atendido => ChipType.success,
        TurnoEstado.cancelado => ChipType.error,
        TurnoEstado.ausente => ChipType.error,
      };

  Future<void> _recordarPorWhatsApp(BuildContext context, WidgetRef ref) async {
    final mascota =
        ref.read(mascotaByIdProvider(turno.mascotaId)).valueOrNull ??
            await ref.read(mascotaByIdProvider(turno.mascotaId).future);
    final propietario = mascota == null
        ? null
        : (ref
                .read(getPropietarioByIdProvider(mascota.propietarioId))
                .valueOrNull ??
            await ref.read(
              getPropietarioByIdProvider(mascota.propietarioId).future,
            ));

    final alerta = Alerta(
      clave: 'turno:${turno.id}',
      tipo: TipoAlerta.turno,
      mascotaId: turno.mascotaId,
      mascotaNombre: mascota?.nombre ?? turno.mascotaId,
      propietarioId: mascota?.propietarioId ?? '',
      propietarioNombre: propietario == null
          ? 'cliente'
          : '${propietario.nombre} ${propietario.apellido}'.trim(),
      fechaEvento: turno.fechaHoraInicio,
      motivo: turno.motivo,
      telefonoRaw: propietario?.telefono ?? '',
    );

    final ok = await ref.read(abrirWhatsAppUseCaseProvider).call(alerta);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo abrir WhatsApp. Verificá el teléfono del cliente.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mascotaNombre =
        ref.watch(mascotaByIdProvider(turno.mascotaId)).valueOrNull?.nombre ??
            turno.mascotaId;
    final veterinarioNombre = ref
            .watch(veterinarioByIdProvider(turno.veterinarioId))
            .valueOrNull
            ?.nombre ??
        turno.veterinarioId;

    final puedeCancelarse = turno.estado.canTransitionTo(TurnoEstado.cancelado);
    final puedeMarcarseAusente =
        turno.estado.canTransitionTo(TurnoEstado.ausente);
    final puedeIniciarAtencion = turno.estado == TurnoEstado.pendiente ||
        turno.estado == TurnoEstado.confirmado;
    final puedeRecordar = turno.estado == TurnoEstado.pendiente ||
        turno.estado == TurnoEstado.confirmado;
    final acciones = <Widget>[
      if (puedeRecordar)
        IconButton(
          key: Key('btn_recordar_whatsapp_${turno.id}'),
          tooltip: 'Recordar por WhatsApp',
          icon: const Icon(Icons.chat),
          onPressed: () => _recordarPorWhatsApp(context, ref),
        ),
      if (puedeIniciarAtencion)
        IconButton(
          key: Key('btn_iniciar_atencion_${turno.id}'),
          tooltip: 'Iniciar atenci�n',
          color: Theme.of(context).colorScheme.primary,
          icon: const Icon(Icons.play_circle_outline),
          onPressed: onIniciarAtencion,
        ),
      if (puedeMarcarseAusente)
        IconButton(
          key: Key('btn_marcar_ausente_${turno.id}'),
          tooltip: 'Marcar ausente',
          icon: const Icon(Icons.person_off),
          onPressed: onMarcarAusente,
        ),
      if (puedeCancelarse)
        IconButton(
          key: Key('btn_cancelar_turno_${turno.id}'),
          tooltip: 'Cancelar turno',
          icon: const Icon(Icons.event_busy),
          onPressed: onCancelar,
        ),
    ];

    return Card(
      key: Key('turno_card_${turno.id}'),
      child: InkWell(
        onTap: () => context.push('/agenda/${turno.id}'),
        child: Padding(
          padding: const EdgeInsets.all(VeteSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      turno.motivo,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  const SizedBox(width: VeteSpacing.sm),
                  Text(DateFormat('HH:mm').format(turno.fechaHoraInicio)),
                ],
              ),
              const SizedBox(height: VeteSpacing.xs),
              Wrap(
                spacing: VeteSpacing.sm,
                runSpacing: VeteSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  VeteChip(
                    label: turno.estado.label,
                    type: _chipType(turno.estado),
                  ),
                  Text('$mascotaNombre · $veterinarioNombre'),
                ],
              ),
              if (acciones.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    children: acciones,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
