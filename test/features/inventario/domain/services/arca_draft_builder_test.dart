import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/config/arca_config.dart';
import 'package:veteproyecto/features/inventario/domain/entities/factura_arca.dart';
import 'package:veteproyecto/features/inventario/domain/services/arca_draft_builder.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';

void main() {
  group('ArcaDraftBuilder', () {
    test('desglosa IVA 21% y arma Factura C para monotributo', () {
      final config = ArcaConfigEnv(
        cuitEmisor: '20123456789',
        puntoVenta: 3,
        esHomologacion: true,
        backendArcaBaseUrl: 'https://backend.test',
        condicionIvaEmisor: 'Responsable Monotributo',
      );
      final builder = ArcaDraftBuilder(config);
      final draft = builder.build(
        lineas: const [
          ArcaLineaVenta(
            descripcion: 'Antiparasitario',
            cantidad: 2,
            precioUnitarioFinal: 121,
            alicuotaIva: 21,
          ),
        ],
      );

      expect(draft.tipo, TipoComprobanteArca.facturaC);
      expect(draft.puntoVenta, 3);
      expect(draft.importeNeto, 200);
      expect(draft.importeIva, 42);
      expect(draft.importeTotal, 242);
      expect(draft.alicuotas.single.porcentaje, 21);
      expect(draft.alicuotas.single.idAfip, 5);
      expect(draft.condicionIvaReceptor, CondicionIvaReceptor.consumidorFinal);
    });

    test('RI a RI con CUIT usa Factura A y DNI toma documento', () {
      final config = ArcaConfigEnv(
        cuitEmisor: '20123456789',
        puntoVenta: 1,
        esHomologacion: false,
        backendArcaBaseUrl: 'https://backend.test',
        condicionIvaEmisor: 'IVA Responsable Inscripto',
      );
      final builder = ArcaDraftBuilder(config);
      final propietario = Propietario(
        id: 'p1',
        nombre: 'Juan',
        apellido: 'Perez',
        dni: '20123456789',
        telefono: '1',
        fechaAlta: DateTime(2025, 1, 1),
      );

      final draft = builder.build(
        lineas: const [
          ArcaLineaVenta(
            descripcion: 'Consulta',
            cantidad: 1,
            precioUnitarioFinal: 110.5,
            alicuotaIva: 10.5,
          ),
        ],
        propietario: propietario,
      );

      expect(draft.tipo, TipoComprobanteArca.facturaA);
      expect(draft.tipoDocumentoReceptor, TipoDocumentoArca.cuit);
      expect(draft.numeroDocumentoReceptor, '20123456789');
      expect(draft.condicionIvaReceptor,
          CondicionIvaReceptor.responsableInscripto);
      expect(draft.alicuotas.single.idAfip, 4);
      expect(draft.importeTotal, 110.5);
    });
  });
}
