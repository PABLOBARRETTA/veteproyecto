/// Registro del log anti-duplicado de recordatorios enviados.
///
/// Se persiste en la caja `recordatorios` bajo la clave namespaced
/// `enviado:{clave}`. La `clave` de negocio es
/// `{tipo}:{entidadId}:{fechaEvento ISO}` (REQ-006).
class RecordatorioEnvioCollection {
  final String clave;
  final DateTime enviadoEn;

  const RecordatorioEnvioCollection({
    required this.clave,
    required this.enviadoEn,
  });

  Map<String, dynamic> toMap() {
    return {
      'clave': clave,
      'enviadoEn': enviadoEn.toIso8601String(),
    };
  }

  factory RecordatorioEnvioCollection.fromMap(Map<String, dynamic> map) {
    return RecordatorioEnvioCollection(
      clave: map['clave'] as String,
      enviadoEn: DateTime.parse(map['enviadoEn'] as String),
    );
  }
}
