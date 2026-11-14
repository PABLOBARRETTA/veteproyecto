import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/presentation/services/historia_clinica_pdf_service.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';

Mascota _makeMascota() => Mascota(
      id: 'mascota-1',
      nombre: 'Firuláis',
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: 'prop-1',
      fechaAlta: DateTime(2024, 1, 1),
    );

Propietario _makePropietario() => Propietario(
      id: 'prop-1',
      nombre: 'Ana',
      apellido: 'Gómez',
      telefono: '1155555555',
      fechaAlta: DateTime(2024, 1, 1),
    );

Consulta _makeConsulta({
  String id = 'c-1',
  DateTime? fecha,
  TipoEvento tipoEvento = TipoEvento.consultaGeneral,
  ConsultaEstado estado = ConsultaEstado.pendiente,
  String motivo = 'Control anual',
  String veterinario = 'Dra. Pérez',
  String? nombreVacuna,
  String? loteVacuna,
  DateTime? fechaVencimientoVacuna,
  String? productoDesparasitante,
  DateTime? fechaVencimientoDesparasitacion,
}) {
  final fechaConsulta = fecha ?? DateTime(2024, 6, 1);
  return Consulta(
    id: id,
    mascotaId: 'mascota-1',
    fechaConsulta: fechaConsulta,
    motivo: motivo,
    veterinario: veterinario,
    adjuntos: const [],
    estado: estado,
    activa: true,
    fechaAlta: fechaConsulta,
    tipoEvento: tipoEvento,
    nombreVacuna: nombreVacuna,
    loteVacuna: loteVacuna,
    fechaVencimientoVacuna: fechaVencimientoVacuna,
    productoDesparasitante: productoDesparasitante,
    fechaVencimientoDesparasitacion: fechaVencimientoDesparasitacion,
  );
}

void main() {
  group('HistoriaClinicaPdfService.buildPdf', () {
    final service = HistoriaClinicaPdfService(
      now: () => DateTime(2026, 11, 14, 10, 30),
    );

    test('generates a valid PDF header with 0 eventos', () async {
      final bytes = await service.buildPdf(
        mascota: _makeMascota(),
        propietario: _makePropietario(),
        eventos: const [],
        compress: false,
      );

      expect(bytes, isNotEmpty);
      expect(latin1.decode(bytes.sublist(0, 4)), '%PDF');
    });

    test('generates a valid PDF header with 1 evento', () async {
      final bytes = await service.buildPdf(
        mascota: _makeMascota(),
        propietario: _makePropietario(),
        eventos: [_makeConsulta()],
        compress: false,
      );

      expect(latin1.decode(bytes.sublist(0, 4)), '%PDF');
    });

    test('generates a valid PDF with 150 eventos', () async {
      final eventos = List.generate(
        150,
        (i) => _makeConsulta(
          id: 'ev-$i',
          fecha: DateTime(2024, 1, 1).add(Duration(days: i)),
          motivo: 'Evento $i',
        ),
      );

      final bytes = await service.buildPdf(
        mascota: _makeMascota(),
        propietario: _makePropietario(),
        eventos: eventos,
        compress: false,
      );

      expect(latin1.decode(bytes.sublist(0, 4)), '%PDF');
    });

    test('renders readable labels instead of raw enum identifiers', () async {
      final bytes = await service.buildPdf(
        mascota: _makeMascota(),
        propietario: _makePropietario(),
        eventos: [
          _makeConsulta(
            tipoEvento: TipoEvento.vacunacion,
            estado: ConsultaEstado.finalizada,
          ),
        ],
        compress: false,
      );

      final content = latin1.decode(bytes, allowInvalid: true);
      expect(content.contains('vacunacion'), isFalse);
      expect(content.contains('finalizada'), isFalse);
      expect(content.contains('consultaGeneral'), isFalse);
    });
  });

  group('HistoriaClinicaPdfService.fileNameFor', () {
    test('builds a stable filename from the injected clock', () {
      final service = HistoriaClinicaPdfService(
        now: () => DateTime(2026, 11, 14),
      );

      final fileName = service.fileNameFor(_makeMascota());

      expect(fileName, 'historia_clinica_Firulis_20261114.pdf');
    });
  });

  group('HistoriaClinicaPdfService.detalleEvento', () {
    final service = HistoriaClinicaPdfService(
      now: () => DateTime(2026, 11, 14),
      diasAnticipacion: 30,
    );

    test('includes vacunación fields and the dose status label', () {
      final consulta = _makeConsulta(
        tipoEvento: TipoEvento.vacunacion,
        nombreVacuna: 'Rabia',
        loteVacuna: 'LOTE-123',
        fechaVencimientoVacuna: DateTime(2026, 12, 10),
      );

      final detalle = service.detalleEvento(consulta);

      expect(detalle, contains('Vacuna: Rabia'));
      expect(detalle, contains('Lote de vacuna: LOTE-123'));
      expect(detalle, contains('Próxima dosis: 10/12/2026'));
      // 10/12/2026 está dentro de la ventana de 30 días → Próxima.
      expect(detalle, contains('Estado de dosis: Próxima'));
    });

    test('includes desparasitación fields', () {
      final consulta = _makeConsulta(
        tipoEvento: TipoEvento.desparasitacion,
        productoDesparasitante: 'Antiparasitario X',
        fechaVencimientoDesparasitacion: DateTime(2027, 3, 5),
      );

      final detalle = service.detalleEvento(consulta);

      expect(detalle, contains('Producto desparasitante: Antiparasitario X'));
      expect(
        detalle,
        contains('Vencimiento de desparasitación: 05/03/2027'),
      );
    });

    test('omits vaccine-only lines for a general consultation', () {
      final detalle = service.detalleEvento(_makeConsulta());

      expect(
        detalle.where((d) => d.startsWith('Vacuna:')),
        isEmpty,
      );
      expect(
        detalle.where((d) => d.startsWith('Estado de dosis:')),
        isEmpty,
      );
    });
  });
}
