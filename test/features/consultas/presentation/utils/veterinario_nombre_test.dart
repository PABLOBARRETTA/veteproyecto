import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/presentation/utils/veterinario_nombre.dart';

class _MockConsulta extends Mock implements Consulta {}

Consulta _consulta({
  String? veterinarioId,
  String veterinario = 'Dr. Legacy',
}) {
  return Consulta.create(
    mascotaId: 'm1',
    fechaConsulta: DateTime(2026, 1, 1),
    motivo: 'Control',
    veterinario: veterinario,
    veterinarioId: veterinarioId,
  );
}

void main() {
  const nombresPorId = <String, String>{
    'u1': 'Dra. Ana',
    'u2': '  Dr. Bruno  ',
  };

  group('resolverNombreVeterinario', () {
    test('usa el nombre del mapa cuando el id está presente', () {
      final consulta = _consulta(veterinarioId: 'u1');

      expect(resolverNombreVeterinario(consulta, nombresPorId), 'Dra. Ana');
    });

    test('recorta espacios del id antes de buscar', () {
      final consulta = _consulta(veterinarioId: '  u1  ');

      expect(resolverNombreVeterinario(consulta, nombresPorId), 'Dra. Ana');
    });

    test('recorta espacios del nombre resuelto', () {
      final consulta = _consulta(veterinarioId: 'u2');

      expect(resolverNombreVeterinario(consulta, nombresPorId), 'Dr. Bruno');
    });

    test('cae al veterinario almacenado si el id no está en el mapa', () {
      final consulta = _consulta(
        veterinarioId: 'desconocido',
        veterinario: 'Dr. Legacy',
      );

      expect(
        resolverNombreVeterinario(consulta, nombresPorId),
        'Dr. Legacy',
      );
    });

    test('cae al veterinario almacenado si no hay id', () {
      final consulta = _consulta(veterinarioId: null);

      expect(
        resolverNombreVeterinario(consulta, nombresPorId),
        'Dr. Legacy',
      );
    });

    test('cae al veterinario almacenado si el id es vacío', () {
      final consulta = _consulta(veterinarioId: '');

      expect(
        resolverNombreVeterinario(consulta, nombresPorId),
        'Dr. Legacy',
      );
    });

    test('recorta espacios del veterinario almacenado al devolverlo', () {
      final consulta = _consulta(veterinario: '  Dr. Legacy  ');

      expect(
        resolverNombreVeterinario(consulta, nombresPorId),
        'Dr. Legacy',
      );
    });

    test('resuelve filas legacy que guardaban el id en veterinario', () {
      final consulta = _consulta(veterinarioId: null, veterinario: 'u1');

      expect(resolverNombreVeterinario(consulta, nombresPorId), 'Dra. Ana');
    });

    test('devuelve "No asignado" cuando no hay id ni veterinario', () {
      final consulta = _MockConsulta();
      when(() => consulta.veterinarioId).thenReturn(null);
      when(() => consulta.veterinario).thenReturn('   ');

      expect(resolverNombreVeterinario(consulta, nombresPorId), 'No asignado');
    });
  });
}
