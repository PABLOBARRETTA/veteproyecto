/// Enum representing animal species/types.
enum Especie {
  /// Dog
  perro,

  /// Cat
  gato,

  /// Bird
  ave,

  /// Reptile
  reptil,

  /// Rodent
  roedor,

  /// Other species
  otro,
}

/// Enum representing biological sex.
enum Sexo {
  /// Male
  macho,

  /// Female
  hembra,
}

/// Extension to get display names for Especie enum.
extension EspecieExtension on Especie {
  String get displayName {
    switch (this) {
      case Especie.perro:
        return 'Perro';
      case Especie.gato:
        return 'Gato';
      case Especie.ave:
        return 'Ave';
      case Especie.reptil:
        return 'Reptil';
      case Especie.roedor:
        return 'Roedor';
      case Especie.otro:
        return 'Otro';
    }
  }
}

/// Extension to get display names for Sexo enum.
extension SexoExtension on Sexo {
  String get displayName {
    switch (this) {
      case Sexo.macho:
        return 'Macho';
      case Sexo.hembra:
        return 'Hembra';
    }
  }
}

/// Condición frente al IVA de un propietario (cliente).
enum CondicionIva {
  /// Consumidor final
  consumidorFinal,

  /// Responsable inscripto
  responsableInscripto,

  /// Monotributo
  monotributo,

  /// Exento
  exento,
}

/// Extension to get display names for CondicionIva enum.
extension CondicionIvaExtension on CondicionIva {
  String get displayName {
    switch (this) {
      case CondicionIva.consumidorFinal:
        return 'Consumidor Final';
      case CondicionIva.responsableInscripto:
        return 'Responsable Inscripto';
      case CondicionIva.monotributo:
        return 'Monotributo';
      case CondicionIva.exento:
        return 'Exento';
    }
  }
}
