import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/recordatorios/domain/usecases/normalizar_telefono_usecase.dart';

void main() {
  const useCase = NormalizarTelefonoUseCase();

  group('NormalizarTelefonoUseCase — REQ-005', () {
    test('formato internacional AR con 9 móvil', () {
      expect(useCase('+54 9 11 1234-5678'), '5491112345678');
    });

    test('formato local AR con 0 troncal y 15 móvil', () {
      expect(useCase('011 15 1234-5678'), '5491112345678');
    });

    test('interior con 0 troncal y 15 móvil', () {
      expect(useCase('0221 15 123-4567'), '5492211234567');
    });

    test('prefijo internacional 00 se descarta', () {
      expect(useCase('0054 9 11 1234-5678'), '5491112345678');
    });

    test('número ya normalizado se mantiene idempotente', () {
      expect(useCase('5491112345678'), '5491112345678');
    });

    test('número local sin 0 troncal ni 15', () {
      expect(useCase('11 1234-5678'), '5491112345678');
    });

    test('no-AR E.164 válido se conserva intacto', () {
      expect(useCase('+1 415 555 2671'), '14155552671');
      expect(useCase('+44 20 7946 0958'), '442079460958');
    });

    test('vacío o sin dígitos es inválido', () {
      expect(useCase(''), isNull);
      expect(useCase('   '), isNull);
      expect(useCase('abc'), isNull);
    });

    test('longitud incorrecta es inválida', () {
      expect(useCase('+54 9 11 1234'), isNull);
      expect(useCase('0221 15 123'), isNull);
    });

    test('validarTelefono refleja la normalización', () {
      expect(useCase.validarTelefono('+54 9 11 1234-5678'), isTrue);
      expect(useCase.validarTelefono('abc'), isFalse);
    });
  });
}
