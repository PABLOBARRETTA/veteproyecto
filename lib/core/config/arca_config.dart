abstract class ArcaConfig {
  /// CUIT emisor (solo dígitos)
  String get cuitEmisor;

  /// Punto de venta habilitado en ARCA
  int get puntoVenta;

  /// true = homologación/testing, false = producción
  bool get esHomologacion;

  String get wsaaUrl => esHomologacion
      ? 'https://wsaahomo.afip.gov.ar/ws/services/LoginCms'
      : 'https://wsaa.afip.gov.ar/ws/services/LoginCms';

  String get wsfev1Url => esHomologacion
      ? 'https://wswhomo.afip.gov.ar/wsfev1/service.asmx'
      : 'https://servicios1.afip.gov.ar/wsfev1/service.asmx';

  /// URL base donde vive el proxy/backend que firma WSAA y habla con ARCA.
  /// La app Flutter NO debe contener la clave privada del certificado.
  String get backendArcaBaseUrl;

  /// Razón social / nombre de fantasía para el comprobante imprimible.
  String get razonSocialEmisor;

  String get domicilioComercial;

  String get condicionIvaEmisor;

  String get inicioActividades;

  bool get configurada =>
      cuitEmisor.trim().isNotEmpty &&
      puntoVenta > 0 &&
      backendArcaBaseUrl.trim().isNotEmpty;
}

class ArcaConfigEnv implements ArcaConfig {
  ArcaConfigEnv({
    String? cuitEmisor,
    int? puntoVenta,
    bool? esHomologacion,
    String? backendArcaBaseUrl,
    String? razonSocialEmisor,
    String? domicilioComercial,
    String? condicionIvaEmisor,
    String? inicioActividades,
  })  : cuitEmisor = cuitEmisor ??
            const String.fromEnvironment('ARCA_CUIT_EMISOR', defaultValue: ''),
        puntoVenta = puntoVenta ??
            const int.fromEnvironment('ARCA_PUNTO_VENTA', defaultValue: 0),
        esHomologacion = esHomologacion ??
            const bool.fromEnvironment('ARCA_HOMOLOGACION', defaultValue: true),
        backendArcaBaseUrl = backendArcaBaseUrl ??
            const String.fromEnvironment('ARCA_BACKEND_URL', defaultValue: ''),
        razonSocialEmisor = razonSocialEmisor ??
            const String.fromEnvironment('ARCA_RAZON_SOCIAL',
                defaultValue: 'Veterinaria'),
        domicilioComercial = domicilioComercial ??
            const String.fromEnvironment('ARCA_DOMICILIO', defaultValue: ''),
        condicionIvaEmisor = condicionIvaEmisor ??
            const String.fromEnvironment('ARCA_CONDICION_IVA_EMISOR',
                defaultValue: 'Responsable Monotributo'),
        inicioActividades = inicioActividades ??
            const String.fromEnvironment('ARCA_INICIO_ACTIVIDADES',
                defaultValue: '');

  @override
  final String cuitEmisor;
  @override
  final int puntoVenta;
  @override
  final bool esHomologacion;
  @override
  final String backendArcaBaseUrl;
  @override
  final String razonSocialEmisor;
  @override
  final String domicilioComercial;
  @override
  final String condicionIvaEmisor;
  @override
  final String inicioActividades;

  @override
  String get wsaaUrl => esHomologacion
      ? 'https://wsaahomo.afip.gov.ar/ws/services/LoginCms'
      : 'https://wsaa.afip.gov.ar/ws/services/LoginCms';

  @override
  String get wsfev1Url => esHomologacion
      ? 'https://wswhomo.afip.gov.ar/wsfev1/service.asmx'
      : 'https://servicios1.afip.gov.ar/wsfev1/service.asmx';

  @override
  bool get configurada =>
      cuitEmisor.trim().isNotEmpty &&
      puntoVenta > 0 &&
      backendArcaBaseUrl.trim().isNotEmpty;
}
