import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/propietario_exceptions.dart';

/// Validaciones de negocio compartidas por los use cases de Propietario.
///
/// Implementa REQ-002: nombre, apellido y teléfono obligatorios, con un DNI
/// opcional de 7 u 8 dígitos.
class PropietarioValidator {
  static const int dniMinDigits = 7;
  static const int dniMaxDigits = 8;

  static final RegExp _dniPattern = RegExp(
    '^\\d{$dniMinDigits,$dniMaxDigits}\$',
  );

  static final RegExp _cuitPattern = RegExp(r'^\d{11}$');

  const PropietarioValidator._();

  static void validate(Propietario propietario) {
    if (propietario.nombre.trim().isEmpty) {
      throw PropietarioValidationException(
        'El nombre es obligatorio',
        field: 'nombre',
      );
    }

    if (propietario.apellido.trim().isEmpty) {
      throw PropietarioValidationException(
        'El apellido es obligatorio',
        field: 'apellido',
      );
    }

    if (propietario.telefono.trim().isEmpty) {
      throw PropietarioValidationException(
        'El teléfono es obligatorio',
        field: 'telefono',
      );
    }

    final dni = propietario.dni?.trim();
    if (dni != null && dni.isNotEmpty && !_dniPattern.hasMatch(dni)) {
      throw PropietarioValidationException(
        'DNI debe contener solo números (7 u 8 dígitos)',
        field: 'dni',
      );
    }

    final cuit = propietario.cuit?.trim();
    if (cuit != null && cuit.isNotEmpty && !_cuitPattern.hasMatch(cuit)) {
      throw PropietarioValidationException(
        'CUIT debe contener 11 dígitos numéricos',
        field: 'cuit',
      );
    }
  }
}
