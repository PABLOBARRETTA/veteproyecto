import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Traduce excepciones técnicas a mensajes claros para el usuario final.
///
/// Centraliza el mapeo de errores de Supabase/PostgreSQL, red y timeouts para
/// que toda la app muestre mensajes en español sin jerga técnica ni detalles
/// internos (nombres de constraints, stack traces, códigos SQLSTATE, etc.).
class ErrorFormatter {
  ErrorFormatter._();

  static const String _mensajeRed =
      'No pudimos conectar con el servidor. Revisá tu conexión a internet e '
      'intentá de nuevo.';

  static const String _mensajeTimeout =
      'La operación tardó demasiado. Revisá tu conexión e intentá de nuevo.';

  static const String _mensajeGenerico =
      'Ocurrió un error inesperado. Intentá de nuevo en unos instantes.';

  static const String _mensajeDniDuplicado =
      'Ya existe un cliente con ese DNI';

  static const String _mensajeEmailDuplicado =
      'El email ya está registrado';

  /// Devuelve un mensaje amigable para [error].
  static String toUserMessage(Object error) {
    if (error is PostgrestException) {
      return _desdePostgrest(error);
    }
    if (error is SocketException || error is HttpException) {
      return _mensajeRed;
    }
    if (error is TimeoutException) {
      return _mensajeTimeout;
    }
    if (_esErrorTecnico(error)) {
      return _mensajeGenerico;
    }

    return _mensajeDeDominio(error) ?? _mensajeGenerico;
  }

  static String _desdePostgrest(PostgrestException error) {
    switch (error.code) {
      case '23505':
        return _violacionUnica(error);
      case '23503':
        return 'No se puede completar la operación porque el registro está '
            'vinculado a otros datos.';
      case '23502':
        return 'Faltan completar campos obligatorios.';
      case '23514':
        return 'Alguno de los datos ingresados no es válido.';
      case '42501':
        return 'No tenés permisos para realizar esta acción.';
      case 'PGRST116':
        return 'El registro que buscás no existe o fue eliminado.';
    }

    if (_pareceErrorDeRed(error.message)) {
      return _mensajeRed;
    }
    return _mensajeGenerico;
  }

  /// El código 23505 puede corresponder a distintos constraints. Se detecta el
  /// campo involucrado a partir del mensaje y, si no alcanza, de [details].
  static String _violacionUnica(PostgrestException error) {
    final texto = '${error.message} ${error.details ?? ''}'.toLowerCase();

    if (texto.contains('dni') || texto.contains('propietarios_dni_key')) {
      return _mensajeDniDuplicado;
    }
    if (texto.contains('email') ||
        texto.contains('correo') ||
        texto.contains('usuarios_email_key')) {
      return _mensajeEmailDuplicado;
    }
    return 'Ya existe un registro con esos datos.';
  }

  static bool _pareceErrorDeRed(String mensaje) {
    final texto = mensaje.toLowerCase();
    return texto.contains('socket') ||
        texto.contains('connection') ||
        texto.contains('failed host lookup') ||
        texto.contains('network is unreachable') ||
        texto.contains('connection refused') ||
        texto.contains('connection reset');
  }

  /// Excepciones de la plataforma o del lenguaje cuyo mensaje no está pensado
  /// para mostrarse al usuario final.
  static bool _esErrorTecnico(Object error) =>
      error is FormatException ||
      error is ArgumentError ||
      error is RangeError ||
      error is TypeError ||
      error is StateError ||
      error is UnsupportedError ||
      error is NoSuchMethodError;

  /// Las excepciones de dominio de la app exponen un `message` ya redactado
  /// para el usuario. Se leen sin acoplar `core` a cada feature.
  static String? _mensajeDeDominio(Object error) {
    try {
      final dynamic candidato = error;
      final dynamic mensaje = candidato.message;
      if (mensaje is String && mensaje.trim().isNotEmpty) {
        return mensaje.trim();
      }
    } catch (_) {
      // La excepción no expone un mensaje legible.
    }

    final coincidencia = RegExp(
      r'^[A-Za-z]+Exception:\s*(.+)$',
    ).firstMatch(error.toString());
    final mensaje = coincidencia?.group(1)?.trim();
    return mensaje == null || mensaje.isEmpty ? null : mensaje;
  }
}
