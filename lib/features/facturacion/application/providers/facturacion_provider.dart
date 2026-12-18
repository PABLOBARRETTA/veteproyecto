import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/configuracion/application/providers/clinica_config_provider.dart';
import 'package:veteproyecto/features/configuracion/domain/entities/clinica_config.dart';

import '../../../../core/providers/supabase_provider.dart';
import '../../domain/entities/comprobante_fiscal.dart';
import '../../domain/repositories/i_comprobantes_repository.dart';
import '../../infrastructure/repositories/comprobantes_repository_supabase_impl.dart';
import '../../presentation/services/comprobante_pdf_service.dart';

final comprobantesRepositoryProvider = Provider<IComprobantesRepository>((ref) {
  return ComprobantesRepositorySupabaseImpl(
    supabase: ref.watch(supabaseClientProvider),
  );
});

final comprobantesRecientesProvider =
    FutureProvider.autoDispose<List<ComprobanteFiscal>>((ref) {
  return ref.watch(comprobantesRepositoryProvider).getRecientes();
});

/// Exportación de recibos de cobro y comprobantes a PDF.
///
/// La cabecera del documento usa la configuración real de la clínica; si aún
/// no cargó se cae a los valores por defecto.
final comprobantePdfServiceProvider = Provider<ComprobantePdfService>((ref) {
  final config =
      ref.watch(clinicaConfigProvider).valueOrNull ?? ClinicaConfig.porDefecto;
  return ComprobantePdfService(clinicaConfig: config);
});
