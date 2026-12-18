import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/config/arca_config.dart';
import 'package:veteproyecto/features/inventario/domain/entities/factura_arca.dart';
import 'package:veteproyecto/features/inventario/infrastructure/services/arca_comprobante_service_http.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('servicio ARCA parsea CAE del backend', () async {
    final client = MockClient((request) async {
      expect(request.url.path, contains('/arca/wsfe/cae'));
      return http.Response(
          '{"cae":"12345678901234","cae_vencimiento":"20261231","numero":42,"observaciones":"ok"}',
          200);
    });
    final service = ArcaComprobanteServiceHttp(
      config: ArcaConfigEnv(
        cuitEmisor: '20123456789',
        puntoVenta: 2,
        esHomologacion: true,
        backendArcaBaseUrl: 'https://backend.test',
      ),
      client: client,
    );

    final res = await service.solicitarCae(ComprobanteFiscalDraft(
      tipo: TipoComprobanteArca.facturaC,
      puntoVenta: 2,
      tipoDocumentoReceptor: TipoDocumentoArca.sinIdentificar,
      numeroDocumentoReceptor: '0',
      condicionIvaReceptor: CondicionIvaReceptor.consumidorFinal,
      fechaComprobante: DateTime(2026, 6, 10),
      importeNeto: 100,
      importeIva: 21,
      importeTotal: 121,
      alicuotas: const [
        AlicuotaIvaArca(
            idAfip: 5, porcentaje: 21, baseImponible: 100, importe: 21)
      ],
    ));

    expect(res.cae, '12345678901234');
    expect(res.numeroComprobante, 42);
    expect(res.caeVencimiento, DateTime(2026, 12, 31));
  });
}
