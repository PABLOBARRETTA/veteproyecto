import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:veteproyecto/features/configuracion/application/providers/clinica_config_provider.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/propietarios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';
import 'package:veteproyecto/features/recordatorios/domain/repositories/i_recordatorios_repository.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/abrir_whatsapp_usecase.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/construir_mensaje_usecase.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/calcular_alertas_usecase.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/marcar_alerta_gestionada_usecase.dart';
import 'package:veteproyecto/features/recordatorios/infrastructure/persistence/recordatorios_dao.dart';
import 'package:veteproyecto/features/recordatorios/infrastructure/repositories/recordatorios_repository_impl.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';

/// DAO sobre la caja `recordatorios` abierta en `openHiveDatabase()`.
final recordatoriosDaoProvider = Provider<RecordatoriosDao>((ref) {
  final box = Hive.box<Map>('recordatorios');
  return RecordatoriosDao(box);
});

final recordatoriosRepositoryProvider = Provider<IRecordatoriosRepository>(
  (ref) => RecordatoriosRepositoryImpl(ref.watch(recordatoriosDaoProvider)),
);

/// Configuración persistida (defaults 48 h / 30 días si no hay datos válidos).
final configuracionProvider =
    FutureProvider.autoDispose<ConfiguracionRecordatorios>((ref) {
  return ref.watch(recordatoriosRepositoryProvider).getConfiguracion();
});

/// Bandeja de alertas: ensambla turnos, consultas, mascotas, propietarios y el
/// log anti-duplicado, y delega el cálculo en [CalcularAlertasUseCase].
///
/// Se recalcula por invalidación explícita ([invalidateRecordatorios]), sin
/// streams ni scheduler (REQ-012).
final alertasProvider = FutureProvider.autoDispose<List<Alerta>>((ref) async {
  final repository = ref.watch(recordatoriosRepositoryProvider);
  final turnosRepository = ref.watch(turnosRepositoryProvider);
  final consultasRepository = ref.watch(consultasRepositoryProvider);
  final mascotasRepository = ref.watch(mascotasRepositoryProvider);
  final propietariosRepository = ref.watch(propietariosRepositoryProvider);

  final config = await repository.getConfiguracion();
  final clavesEnviadas = await repository.getClavesEnviadas();

  final now = DateTime.now();
  final ventanaTurnos = Duration(hours: config.anticipacionTurnosHoras);
  final ventanaSanitarias = Duration(days: config.anticipacionSanitariasDias);
  final ventana = ventanaTurnos > ventanaSanitarias
      ? ventanaTurnos
      : ventanaSanitarias;
  final fin = now.add(ventana);

  final turnos = await turnosRepository.getTurnosByRangoFecha(now, fin);
  final consultas = await consultasRepository.getAllActivas();

  final mascotas = {
    for (final mascota in await mascotasRepository.getAll())
      mascota.id: mascota,
  };
  final propietarios = {
    for (final propietario in await propietariosRepository.getAll())
      propietario.id: propietario,
  };

  return const CalcularAlertasUseCase().call(
    turnos: turnos,
    consultas: consultas,
    mascotas: mascotas,
    propietarios: propietarios,
    config: config,
    clavesEnviadas: clavesEnviadas,
    now: now,
  );
});

/// Cantidad de alertas pendientes para el badge de navegación.
final badgeCountProvider = Provider.autoDispose<int>((ref) {
  return ref.watch(alertasProvider).maybeWhen(
        data: (alertas) => alertas.length,
        orElse: () => 0,
      );
});

/// Lanzador externo de WhatsApp. Se inyecta para poder testear la UI sin
/// plugins; en producción abre la app externa (REQ-004).
final whatsAppLauncherProvider = Provider<WhatsAppLauncher>((ref) {
  return (uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
});

/// Apertura de WhatsApp con normalización de teléfono y mensaje por tipo.
///
/// El pie del mensaje usa los datos reales de la clínica configurados en
/// `configuracion` (nombre, teléfono y dirección).
final abrirWhatsAppUseCaseProvider = Provider<AbrirWhatsAppUseCase>((ref) {
  return AbrirWhatsAppUseCase(
    launcher: ref.watch(whatsAppLauncherProvider),
    construirMensaje: ConstruirMensajeUseCase(
      datosClinica: ref.watch(datosClinicaProvider),
    ),
  );
});

/// Registro local de la alerta gestionada (REQ-006).
final marcarAlertaGestionadaUseCaseProvider =
    Provider<MarcarAlertaGestionadaUseCase>((ref) {
  return MarcarAlertaGestionadaUseCase(
    ref.watch(recordatoriosRepositoryProvider),
  );
});

/// Invalida la bandeja, el badge y la configuración tras mutaciones de turnos,
/// consultas o configuración (REQ-012).
void invalidateRecordatorios(void Function(ProviderOrFamily) invalidate) {
  invalidate(alertasProvider);
  invalidate(badgeCountProvider);
  invalidate(configuracionProvider);
}
