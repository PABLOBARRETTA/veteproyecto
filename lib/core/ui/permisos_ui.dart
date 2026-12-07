import 'package:flutter/material.dart';

/// Mensaje exigido por REQ-094 / REQ-002 cuando una acción se dispara sin permiso.
const String mensajeAccionDenegada = 'No tiene permisos para esta operación';

/// Muestra el feedback de acción denegada sin mutar datos.
void mostrarAccionDenegada(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(mensajeAccionDenegada),
      backgroundColor: Colors.red,
    ),
  );
}

/// Ejecuta [accion] sólo si [puede] sigue siendo verdadero en el momento del
/// disparo; de lo contrario muestra el mensaje de REQ-094 y no produce efectos.
Future<void> ejecutarConPermiso({
  required BuildContext context,
  required bool puede,
  required Future<void> Function() accion,
}) async {
  if (!puede) {
    mostrarAccionDenegada(context);
    return;
  }
  await accion();
}
