import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';
import 'package:veteproyecto/features/mascotas/domain/exceptions/mascota_exceptions.dart';

/// Validaciones de negocio compartidas por los use cases de Mascota.
///
/// Implementa REQ-013 (campos requeridos), REQ-014 (peso),
/// REQ-015 (fecha de nacimiento) y parte de REQ-016 (propietario).
class MascotaValidator {
  static const int nombreMaxLength = 50;
  static const double pesoMax = 999.99;

  const MascotaValidator._();

  static void validate(Mascota mascota) {
    final nombre = mascota.nombre.trim();
    if (nombre.isEmpty) {
      throw MascotaValidationException(
        'El nombre es obligatorio',
        field: 'nombre',
      );
    }
    if (nombre.length > nombreMaxLength) {
      throw MascotaValidationException(
        'Máximo $nombreMaxLength caracteres',
        field: 'nombre',
      );
    }

    if (mascota.propietarioId.trim().isEmpty) {
      throw MascotaValidationException(
        'El propietario es obligatorio',
        field: 'propietarioId',
      );
    }

    final peso = mascota.peso;
    if (peso != null) {
      if (peso <= 0) {
        throw MascotaValidationException(
          'El peso debe ser positivo',
          field: 'peso',
        );
      }
      if (peso > pesoMax) {
        throw MascotaValidationException(
          'Peso máximo: $pesoMax kg',
          field: 'peso',
        );
      }
      final scaled = peso * 100;
      if ((scaled - scaled.roundToDouble()).abs() > 1e-9) {
        throw MascotaValidationException(
          'Peso inválido (máx 2 decimales)',
          field: 'peso',
        );
      }
    }

    final fechaNacimiento = mascota.fechaNacimiento;
    if (fechaNacimiento != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final birth = DateTime(
        fechaNacimiento.year,
        fechaNacimiento.month,
        fechaNacimiento.day,
      );
      if (birth.isAfter(today)) {
        throw MascotaValidationException(
          'La fecha no puede ser futura',
          field: 'fechaNacimiento',
        );
      }
    }
  }

  /// Valida la integridad referencial del propietario (REQ-016).
  ///
  /// El propietario debe existir y estar activo para poder asociar mascotas.
  static void validatePropietario(Propietario? propietario) {
    if (propietario == null) {
      throw MascotaValidationException(
        'Propietario no encontrado',
        field: 'propietarioId',
      );
    }
    if (!propietario.estado) {
      throw MascotaValidationException(
        'El propietario seleccionado está inactivo',
        field: 'propietarioId',
      );
    }
  }
}
