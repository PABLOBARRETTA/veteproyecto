import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:veteproyecto/core/providers/supabase_provider.dart';
import 'package:veteproyecto/features/configuracion/domain/entities/clinica_config.dart';
import 'package:veteproyecto/features/configuracion/domain/repositories/i_clinica_config_repository.dart';
import 'package:veteproyecto/features/configuracion/infrastructure/persistence/clinica_config_dao.dart';
import 'package:veteproyecto/features/configuracion/infrastructure/repositories/clinica_config_repository_hibrido.dart';
import 'package:veteproyecto/features/configuracion/infrastructure/repositories/clinica_config_repository_local_impl.dart';
import 'package:veteproyecto/features/configuracion/infrastructure/repositories/clinica_config_repository_supabase_impl.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/datos_clinica.dart';

/// DAO sobre la caja `configuracion` abierta en `openHiveDatabase()`.
final clinicaConfigDaoProvider = Provider<ClinicaConfigDao>((ref) {
  return ClinicaConfigDao(() => Hive.box<Map>(ClinicaConfigDao.boxName));
});

/// Remoto (Supabase) con espejo local para tolerar cortes de red.
final clinicaConfigRepositoryProvider =
    Provider<IClinicaConfigRepository>((ref) {
  return ClinicaConfigRepositoryHibrido(
    remoto: ClinicaConfigRepositorySupabaseImpl(
      supabase: ref.watch(supabaseClientProvider),
    ),
    local: ClinicaConfigRepositoryLocalImpl(
      ref.watch(clinicaConfigDaoProvider),
    ),
  );
});

/// Configuración institucional vigente.
final clinicaConfigProvider = FutureProvider<ClinicaConfig>((ref) {
  return ref.watch(clinicaConfigRepositoryProvider).getConfig();
});

/// Datos de la clínica usados por recordatorios y comprobantes.
///
/// Mientras la configuración carga (o si falla) se usan los defaults, para que
/// los flujos de envío nunca se bloqueen por un tema de red.
final datosClinicaProvider = Provider<DatosClinica>((ref) {
  final config =
      ref.watch(clinicaConfigProvider).valueOrNull ?? ClinicaConfig.porDefecto;
  return DatosClinica.desdeClinicaConfig(config);
});
