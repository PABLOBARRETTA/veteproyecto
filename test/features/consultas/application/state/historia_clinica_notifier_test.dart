import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/application/state/historia_clinica_notifier.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';

Consulta _consulta({
  required String id,
  required DateTime fecha,
  TipoEvento tipoEvento = TipoEvento.consultaGeneral,
  String veterinario = 'Dr. García',
}) {
  return Consulta(
    id: id,
    mascotaId: 'mascota-1',
    fechaConsulta: fecha,
    motivo: 'Control $id',
    veterinario: veterinario,
    adjuntos: const [],
    estado: ConsultaEstado.finalizada,
    activa: true,
    fechaAlta: fecha,
    tipoEvento: tipoEvento,
  );
}

/// 45 consultas con fechas ascendentes y tipos alternados
/// (pares = vacunacion, impares = consultaGeneral).
List<Consulta> _volumen(int count) {
  return List.generate(
    count,
    (i) => _consulta(
      id: 'c$i',
      fecha: DateTime(2024, 1, 1).add(Duration(days: i)),
      tipoEvento: i.isEven ? TipoEvento.vacunacion : TipoEvento.consultaGeneral,
    ),
  );
}

void main() {
  late HistoriaClinicaNotifier notifier;

  setUp(() {
    notifier = HistoriaClinicaNotifier();
  });

  group('HistoriaClinicaNotifier — navegación (REQ-023)', () {
    test('pagina por defecto 20 con rango visible y orden DESC', () {
      notifier.updateConsultas(_volumen(45));

      expect(notifier.state.totalPages, 3);
      expect(notifier.state.pageItems, hasLength(20));
      expect(notifier.state.rangoVisible, '1-20 de 45');
      // El más reciente primero (orden DESC por fecha).
      expect(notifier.state.pageItems.first.id, 'c44');
      expect(notifier.state.currentPage, 1);
    });

    test('nextPage avanza dentro del rango y muestra el subconjunto', () {
      notifier.updateConsultas(_volumen(45));

      notifier.nextPage();

      expect(notifier.state.currentPage, 2);
      expect(notifier.state.rangoVisible, '21-40 de 45');
      expect(notifier.state.pageItems.first.id, 'c24');

      notifier.nextPage();

      expect(notifier.state.currentPage, 3);
      expect(notifier.state.pageItems, hasLength(5));
      expect(notifier.state.rangoVisible, '41-45 de 45');
    });

    test('nextPage no excede la última página', () {
      notifier.updateConsultas(_volumen(45));

      notifier.nextPage();
      notifier.nextPage();
      notifier.nextPage();

      expect(notifier.state.currentPage, 3);

      notifier.previousPage();
      notifier.previousPage();
      notifier.previousPage();
      notifier.previousPage();

      expect(notifier.state.currentPage, 1);
    });
  });

  group('HistoriaClinicaNotifier — página fuera de rango (REQ-023)', () {
    test('clamp cuando la sincronización de datos reduce los resultados', () {
      notifier.updateConsultas(_volumen(45));
      notifier.nextPage();
      notifier.nextPage();
      expect(notifier.state.currentPage, 3);

      notifier.updateConsultas(_volumen(10));

      expect(notifier.state.totalPages, 1);
      expect(notifier.state.currentPage, 1);
      expect(notifier.state.pageItems, hasLength(10));
    });

    test('clamp con filtros activos preservando los filtros', () {
      notifier.updateConsultas(_volumen(45));
      notifier.updateFiltroTipoEvento(TipoEvento.vacunacion);
      // 23 vacunas (índices pares) → 2 páginas filtradas.
      expect(notifier.state.totalPages, 2);
      notifier.nextPage();
      expect(notifier.state.currentPage, 2);

      // Solo 8 vacunas (índices pares de 0-14) en el nuevo lote → una página.
      notifier.updateConsultas(_volumen(15));

      expect(notifier.state.filtroTipoEvento, TipoEvento.vacunacion);
      expect(notifier.state.totalPages, 1);
      expect(notifier.state.currentPage, 1);
      expect(notifier.state.pageItems, hasLength(8));
    });

    test('filtros que reducen resultados muestran página válida', () {
      notifier.updateConsultas(_volumen(45));
      notifier.nextPage();
      notifier.nextPage();
      expect(notifier.state.currentPage, 3);

      notifier.updateFiltroTipoEvento(TipoEvento.vacunacion);

      expect(notifier.state.currentPage, 1);
      expect(notifier.state.pageItems, isNotEmpty);
      expect(
        notifier.state.pageItems
            .every((c) => c.tipoEvento == TipoEvento.vacunacion),
        isTrue,
      );
    });
  });

  group('HistoriaClinicaNotifier — filtros combinables (REQ-024)', () {
    test('tipo + veterinario parcial case-insensitive', () {
      notifier.updateConsultas([
        _consulta(
          id: 'v1',
          fecha: DateTime(2024, 5, 10),
          tipoEvento: TipoEvento.vacunacion,
          veterinario: 'Dra. Martínez',
        ),
        _consulta(
          id: 'v2',
          fecha: DateTime(2024, 5, 11),
          tipoEvento: TipoEvento.vacunacion,
          veterinario: 'Dr. García',
        ),
        _consulta(
          id: 'c1',
          fecha: DateTime(2024, 5, 12),
          tipoEvento: TipoEvento.cirugia,
          veterinario: 'Dra. Martínez',
        ),
      ]);

      notifier.updateFiltroTipoEvento(TipoEvento.vacunacion);
      expect(
        notifier.state.filteredConsultas.map((c) => c.id).toList(),
        ['v2', 'v1'],
      );

      notifier.updateFiltroVeterinario('MARTÍ');
      expect(
        notifier.state.filteredConsultas.map((c) => c.id).toList(),
        ['v1'],
      );

      notifier.updateFiltroVeterinario('garc');
      expect(
        notifier.state.filteredConsultas.map((c) => c.id).toList(),
        ['v2'],
      );
    });

    test('rango de fechas inclusivo combinable con tipo', () {
      notifier.updateConsultas([
        _consulta(id: 'e1', fecha: DateTime(2024, 1, 10)),
        _consulta(
          id: 'e2',
          fecha: DateTime(2024, 6, 15),
          tipoEvento: TipoEvento.vacunacion,
        ),
        _consulta(
          id: 'e3',
          fecha: DateTime(2024, 6, 20),
          tipoEvento: TipoEvento.vacunacion,
        ),
        _consulta(id: 'e4', fecha: DateTime(2025, 3, 1)),
      ]);

      notifier.setFechaDesde(DateTime(2024, 6, 15));
      expect(
        notifier.state.filteredConsultas.map((c) => c.id).toList(),
        ['e4', 'e3', 'e2'],
      );

      notifier.setFechaHasta(DateTime(2024, 12, 31));
      expect(
        notifier.state.filteredConsultas.map((c) => c.id).toList(),
        ['e3', 'e2'],
      );

      notifier.updateFiltroTipoEvento(TipoEvento.vacunacion);
      expect(
        notifier.state.filteredConsultas.map((c) => c.id).toList(),
        ['e3', 'e2'],
      );

      notifier.clearFilters();
      expect(notifier.state.filteredConsultas, hasLength(4));
      expect(notifier.state.hasActiveFilters, isFalse);
    });
  });

  group('HistoriaClinicaNotifier — sin resultados (REQ-024)', () {
    test('estado vacío con filtros y limpieza restaura todo', () {
      notifier.updateConsultas(_volumen(3));

      notifier.updateFiltroVeterinario('nadie coincide');

      expect(notifier.state.filteredConsultas, isEmpty);
      expect(notifier.state.totalPages, 0);
      expect(notifier.state.pageItems, isEmpty);
      expect(notifier.state.rangoVisible, 'Sin eventos');
      expect(notifier.state.hasActiveFilters, isTrue);

      notifier.clearFilters();

      expect(notifier.state.filteredConsultas, hasLength(3));
      expect(notifier.state.totalPages, 1);
      expect(notifier.state.currentPage, 1);
      expect(notifier.state.hasActiveFilters, isFalse);
    });
  });
}
