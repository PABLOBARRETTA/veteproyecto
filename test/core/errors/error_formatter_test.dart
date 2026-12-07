import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart' as errors;

class _ErrorDeDominio implements Exception {
  final String message;

  _ErrorDeDominio(this.message);
}

class _ErrorSinMensaje implements Exception {}

void main() {
  group('errors.ErrorFormatter.toUserMessage', () {
    test('traduce una violación de DNI duplicado', () {
      final error = PostgrestException(
        message: 'duplicate key value violates unique constraint '
            '"propietarios_dni_key"',
        code: '23505',
      );

      expect(
        errors.ErrorFormatter.toUserMessage(error),
        'Ya existe un cliente con ese DNI',
      );
    });

    test('traduce una violación de email duplicado', () {
      final error = PostgrestException(
        message: 'duplicate key value violates unique constraint '
            '"propietarios_email_key"',
        code: '23505',
      );

      expect(
        errors.ErrorFormatter.toUserMessage(error),
        'El email ya está registrado',
      );
    });

    test('traduce una violación de clave foránea (23503)', () {
      final error = PostgrestException(
        message: 'insert or update on table violates foreign key constraint',
        code: '23503',
      );

      final mensaje = errors.ErrorFormatter.toUserMessage(error);
      expect(mensaje, contains('vinculado a otros datos'));
      expect(mensaje, isNot(contains('constraint')));
    });

    test('traduce errores de red', () {
      expect(
        errors.ErrorFormatter.toUserMessage(
          const SocketException('Failed host lookup'),
        ),
        contains('conexión a internet'),
      );
    });

    test('traduce timeouts', () {
      expect(
        errors.ErrorFormatter.toUserMessage(TimeoutException('too slow')),
        contains('tardó demasiado'),
      );
    });

    test('conserva el mensaje de una excepción de dominio', () {
      expect(
        errors.ErrorFormatter.toUserMessage(
          _ErrorDeDominio('El nombre es obligatorio'),
        ),
        'El nombre es obligatorio',
      );
    });

    test('usa un mensaje genérico para excepciones desconocidas', () {
      expect(
        errors.ErrorFormatter.toUserMessage(_ErrorSinMensaje()),
        contains('error inesperado'),
      );
    });

    test('no expone jerga técnica de excepciones del lenguaje', () {
      expect(
        errors.ErrorFormatter.toUserMessage(const FormatException('0xDEADBEEF')),
        contains('error inesperado'),
      );
    });
  });
}
