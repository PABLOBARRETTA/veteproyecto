import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/reportes/domain/models/periodo_reporte.dart';

void main() {
  final ahora = DateTime(2026, 11, 16, 14, 30);

  group('PeriodoReporte.mesActual', () {
    test('abarca el mes calendario actual con fin exclusivo', () {
      final periodo = PeriodoReporte.mesActual(ahora: ahora);

      expect(periodo.inicio, DateTime(2026, 11, 1));
      expect(periodo.fin, DateTime(2026, 12, 1));
      expect(periodo.preset, PresetPeriodo.mesActual);
    });

    test('normaliza el inicio a las 00:00', () {
      final periodo = PeriodoReporte.mesActual(ahora: ahora);

      expect(periodo.inicio.hour, 0);
      expect(periodo.inicio.minute, 0);
      expect(periodo.fin.hour, 0);
      expect(periodo.fin.minute, 0);
    });
  });

  group('PeriodoReporte.ultimosMeses', () {
    test('últimos 3 meses incluye el mes actual', () {
      final periodo = PeriodoReporte.ultimosMeses(3, ahora: ahora);

      expect(periodo.inicio, DateTime(2026, 9, 1));
      expect(periodo.fin, DateTime(2026, 12, 1));
      expect(periodo.preset, PresetPeriodo.ultimos3Meses);
    });

    test('últimos 6 meses arranca en junio 2026', () {
      final periodo = PeriodoReporte.ultimosMeses(6, ahora: ahora);

      expect(periodo.inicio, DateTime(2026, 6, 1));
      expect(periodo.fin, DateTime(2026, 12, 1));
      expect(periodo.preset, PresetPeriodo.ultimos6Meses);
    });

    test('últimos 12 meses cruza el año anterior', () {
      final periodo = PeriodoReporte.ultimosMeses(12, ahora: ahora);

      expect(periodo.inicio, DateTime(2025, 12, 1));
      expect(periodo.fin, DateTime(2026, 12, 1));
      expect(periodo.preset, PresetPeriodo.ultimos12Meses);
    });

    test('rechaza cantidades de meses fuera de los presets', () {
      expect(
        () => PeriodoReporte.ultimosMeses(4, ahora: ahora),
        throwsArgumentError,
      );
      expect(
        () => PeriodoReporte.ultimosMeses(0, ahora: ahora),
        throwsArgumentError,
      );
      expect(
        () => PeriodoReporte.ultimosMeses(-1, ahora: ahora),
        throwsArgumentError,
      );
    });
  });

  group('PeriodoReporte.personalizado', () {
    test('normaliza a días completos con fin exclusivo', () {
      final periodo = PeriodoReporte.personalizado(
        DateTime(2026, 9, 1, 15, 30),
        DateTime(2026, 9, 30, 23, 59),
      );

      expect(periodo.inicio, DateTime(2026, 9, 1));
      expect(periodo.fin, DateTime(2026, 10, 1));
      expect(periodo.preset, PresetPeriodo.personalizado);
    });

    test('permite un rango de un solo día', () {
      final periodo = PeriodoReporte.personalizado(
        DateTime(2026, 9, 15),
        DateTime(2026, 9, 15),
      );

      expect(periodo.inicio, DateTime(2026, 9, 15));
      expect(periodo.fin, DateTime(2026, 9, 16));
    });

    test('rechaza un rango con fin anterior al inicio', () {
      expect(
        () => PeriodoReporte.personalizado(
          DateTime(2026, 9, 30),
          DateTime(2026, 9, 29),
        ),
        throwsArgumentError,
      );
    });
  });

  group('PeriodoReporte.contiene', () {
    final periodo = PeriodoReporte.personalizado(
      DateTime(2026, 9, 1),
      DateTime(2026, 9, 30),
    );

    test('incluye el borde inferior', () {
      expect(periodo.contiene(DateTime(2026, 9, 1)), isTrue);
    });

    test('incluye una fecha dentro del rango', () {
      expect(periodo.contiene(DateTime(2026, 9, 15, 12)), isTrue);
    });

    test('excluye el borde superior exclusivo', () {
      expect(periodo.contiene(DateTime(2026, 10, 1)), isFalse);
    });

    test('excluye fechas anteriores al inicio', () {
      expect(periodo.contiene(DateTime(2026, 8, 31, 23, 59)), isFalse);
    });

    test('incluye el último instante del último día', () {
      expect(
        periodo.contiene(DateTime(2026, 9, 30, 23, 59, 59)),
        isTrue,
      );
    });
  });
}
