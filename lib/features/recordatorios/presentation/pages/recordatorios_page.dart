import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/recordatorios/presentation/widgets/alerta_card.dart';
import 'package:veteproyecto/features/usuarios/application/providers/usuarios_provider.dart';
import 'package:veteproyecto/features/usuarios/domain/entities/permiso.dart';

/// Filtro de la bandeja unificada (REQ-003).
enum FiltroRecordatorios { todas, turnos, sanitarias }

/// Bandeja unificada de turnos próximos y alertas sanitarias.
///
/// La lista llega ordenada por `fechaEvento` ascendente desde
/// `CalcularAlertasUseCase`; la página solo filtra por tipo.
class RecordatoriosPage extends ConsumerStatefulWidget {
  const RecordatoriosPage({super.key});

  @override
  ConsumerState<RecordatoriosPage> createState() => _RecordatoriosPageState();
}

class _RecordatoriosPageState extends ConsumerState<RecordatoriosPage> {
  FiltroRecordatorios _filtro = FiltroRecordatorios.todas;
  final Set<String> _enviando = <String>{};

  List<Alerta> _filtrar(List<Alerta> alertas) {
    return switch (_filtro) {
      FiltroRecordatorios.todas => alertas,
      FiltroRecordatorios.turnos =>
        alertas.where((a) => a.tipo == TipoAlerta.turno).toList(),
      FiltroRecordatorios.sanitarias =>
        alertas.where((a) => a.tipo != TipoAlerta.turno).toList(),
    };
  }

  Future<void> _enviar(Alerta alerta) async {
    if (_enviando.contains(alerta.clave)) return;
    setState(() => _enviando.add(alerta.clave));

    try {
      final abierto = await ref.read(abrirWhatsAppUseCaseProvider).call(alerta);
      if (!mounted) return;

      if (!abierto) {
        _mostrarMensaje(
          'No se pudo abrir WhatsApp. La alerta sigue pendiente.',
        );
        return;
      }

      await ref.read(marcarAlertaGestionadaUseCaseProvider).call(alerta);
      invalidateRecordatorios(ref.invalidate);
      if (!mounted) return;
      _mostrarMensaje('WhatsApp abierto. Alerta marcada como gestionada.');
    } finally {
      if (mounted) {
        setState(() => _enviando.remove(alerta.clave));
      }
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alertasAsync = ref.watch(alertasProvider);
    final puedeConfigurar =
        ref.watch(puedeProvider(Permiso.recordatoriosConfigurar));

    return Scaffold(
      appBar: VeteAppBar(
        title: 'Recordatorios',
        actions: [
          if (puedeConfigurar)
            IconButton(
              key: const Key('btn_configuracion_recordatorios'),
              tooltip: 'Configuración de recordatorios',
              icon: const Icon(Icons.settings),
              onPressed: () => context.push('/recordatorios/configuracion'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(VeteSpacing.md),
            child: SegmentedButton<FiltroRecordatorios>(
              key: const Key('filtro_recordatorios'),
              segments: const [
                ButtonSegment(
                  value: FiltroRecordatorios.todas,
                  label: Text('Todas'),
                ),
                ButtonSegment(
                  value: FiltroRecordatorios.turnos,
                  label: Text('Turnos'),
                ),
                ButtonSegment(
                  value: FiltroRecordatorios.sanitarias,
                  label: Text('Sanitarias'),
                ),
              ],
              selected: {_filtro},
              onSelectionChanged: (seleccion) =>
                  setState(() => _filtro = seleccion.first),
            ),
          ),
          Expanded(
            child: alertasAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Text('Error al cargar recordatorios: $error'),
              ),
              data: (alertas) {
                final filtradas = _filtrar(alertas);
                if (filtradas.isEmpty) {
                  return Center(
                    child: Text(
                      _filtro == FiltroRecordatorios.todas
                          ? 'No hay recordatorios pendientes'
                          : 'No hay alertas de este tipo',
                      key: const Key('recordatorios_vacio'),
                    ),
                  );
                }
                return ListView.builder(
                  key: const Key('lista_recordatorios'),
                  padding: const EdgeInsets.fromLTRB(
                    VeteSpacing.md,
                    0,
                    VeteSpacing.md,
                    VeteSpacing.xl,
                  ),
                  itemCount: filtradas.length,
                  itemBuilder: (context, index) {
                    final alerta = filtradas[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: VeteSpacing.sm),
                      child: AlertaCard(
                        alerta: alerta,
                        enviando: _enviando.contains(alerta.clave),
                        onWhatsApp: () => _enviar(alerta),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
