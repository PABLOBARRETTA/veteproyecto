import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/construir_mensaje_usecase.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/normalizar_telefono_usecase.dart';

typedef WhatsAppLauncher = Future<bool> Function(Uri uri);

class AbrirWhatsAppUseCase {
  final NormalizarTelefonoUseCase _normalizarTelefono;
  final ConstruirMensajeUseCase _construirMensaje;
  final WhatsAppLauncher _launcher;

  AbrirWhatsAppUseCase({
    NormalizarTelefonoUseCase? normalizarTelefono,
    ConstruirMensajeUseCase? construirMensaje,
    required WhatsAppLauncher launcher,
  })  : _normalizarTelefono =
            normalizarTelefono ?? const NormalizarTelefonoUseCase(),
        _construirMensaje = construirMensaje ?? const ConstruirMensajeUseCase(),
        _launcher = launcher;

  Uri? construirUri(Alerta alerta) {
    final telefono = _normalizarTelefono(alerta.telefonoRaw);
    if (telefono == null) return null;
    final mensaje = _construirMensaje(alerta);
    return Uri.https('wa.me', '/$telefono', {'text': mensaje});
  }

  Future<bool> call(Alerta alerta) async {
    final uri = construirUri(alerta);
    if (uri == null) return false;
    return _launcher(uri);
  }

  Uri? construirUriGrupal(List<Alerta> alertas) {
    if (alertas.isEmpty) return null;
    final telefono = _normalizarTelefono(alertas.first.telefonoRaw);
    if (telefono == null) return null;
    final mensaje = _construirMensaje.grupal(alertas);
    return Uri.https('wa.me', '/$telefono', {'text': mensaje});
  }

  Future<bool> callGrupo(List<Alerta> alertas) async {
    final uri = construirUriGrupal(alertas);
    if (uri == null) return false;
    return _launcher(uri);
  }
}
