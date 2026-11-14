import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/domain/usecases/calcular_estado_dosis_usecase.dart';

void main() {
  const useCase = CalcularEstadoDosisUseCase();
  final now = DateTime(2026, 6, 1, 12);

  group('CalcularEstadoDosisUseCase', () {
    test('debe devolver sinFecha cuando no hay próxima dosis', () {
      expect(
        useCase(proximaDosis: null, now: now, diasAnticipacion: 30),
        EstadoDosis.sinFecha,
      );
    });

    test('debe devolver vencida cuando la próxima dosis es anterior a hoy', () {
      expect(
        useCase(
          proximaDosis: DateTime(2026, 5, 31),
          now: now,
          diasAnticipacion: 30,
        ),
        EstadoDosis.vencida,
      );
    });

    test('debe devolver vencida ignorando la hora del día', () {
      expect(
        useCase(
          proximaDosis: DateTime(2026, 5, 31, 23, 59),
          now: now,
          diasAnticipacion: 30,
        ),
        EstadoDosis.vencida,
      );
    });

    test('debe devolver proxima cuando la próxima dosis es hoy (borde)', () {
      expect(
        useCase(
          proximaDosis: DateTime(2026, 6, 1, 8),
          now: now,
          diasAnticipacion: 30,
        ),
        EstadoDosis.proxima,
      );
    });

    test('debe devolver proxima en el límite exacto de la ventana', () {
      expect(
        useCase(
          proximaDosis: DateTime(2026, 7, 1),
          now: now,
          diasAnticipacion: 30,
        ),
        EstadoDosis.proxima,
      );
    });

    test('debe devolver alDia un día después de la ventana', () {
      expect(
        useCase(
          proximaDosis: DateTime(2026, 7, 2),
          now: now,
          diasAnticipacion: 30,
        ),
        EstadoDosis.alDia,
      );
    });

    test('con ventana 0, hoy es proxima y mañana es alDia', () {
      expect(
        useCase(
          proximaDosis: DateTime(2026, 6, 1, 23),
          now: now,
          diasAnticipacion: 0,
        ),
        EstadoDosis.proxima,
      );
      expect(
        useCase(
          proximaDosis: DateTime(2026, 6, 2),
          now: now,
          diasAnticipacion: 0,
        ),
        EstadoDosis.alDia,
      );
    });
  });
}
