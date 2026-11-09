import 'package:meta/meta.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';

/// Tamaño de página por defecto para el listado de mascotas (REQ-007).
const int defaultMascotasPageSize = 20;

/// Longitud mínima de búsqueda para ejecutar un filtro (REQ-010).
const int minMascotaSearchLength = 2;

/// Criterios de listado de mascotas para la UI.
///
/// Agrupa búsqueda (REQ-010/011/012), filtro por propietario (REQ-008),
/// toggle de inactivas y paginación (REQ-007).
@immutable
class MascotasQuery {
  final String search;
  final String? propietarioId;
  final bool showInactive;
  final int page;
  final int pageSize;

  const MascotasQuery({
    this.search = '',
    this.propietarioId,
    this.showInactive = false,
    this.page = 1,
    this.pageSize = defaultMascotasPageSize,
  });

  String get normalizedSearch => search.trim().toLowerCase();

  MascotasQuery copyWith({
    String? search,
    String? propietarioId,
    bool clearPropietario = false,
    bool? showInactive,
    int? page,
    int? pageSize,
  }) {
    return MascotasQuery(
      search: search ?? this.search,
      propietarioId:
          clearPropietario ? null : (propietarioId ?? this.propietarioId),
      showInactive: showInactive ?? this.showInactive,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MascotasQuery &&
        other.search == search &&
        other.propietarioId == propietarioId &&
        other.showInactive == showInactive &&
        other.page == page &&
        other.pageSize == pageSize;
  }

  @override
  int get hashCode =>
      Object.hash(search, propietarioId, showInactive, page, pageSize);
}

/// Resultado paginado de un listado de mascotas.
@immutable
class PagedMascotas {
  final List<Mascota> items;
  final int totalItems;
  final int page;
  final int pageSize;
  final int totalPages;

  /// Mascota cuyo id coincide exactamente con la búsqueda (REQ-011).
  final Mascota? exactIdMatch;

  const PagedMascotas({
    required this.items,
    required this.totalItems,
    required this.page,
    required this.pageSize,
    required this.totalPages,
    this.exactIdMatch,
  });

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
  bool get hasPreviousPage => page > 1;
  bool get hasNextPage => page < totalPages;

  int get firstItemNumber =>
      totalItems == 0 ? 0 : ((page - 1) * pageSize) + 1;

  int get lastItemNumber =>
      totalItems == 0 ? 0 : firstItemNumber + items.length - 1;
}

/// Aplica búsqueda, filtros y paginación sobre una lista en memoria.
///
/// Función pura: no accede a persistencia ni a estado global.
PagedMascotas queryMascotas({
  required List<Mascota> mascotas,
  required MascotasQuery query,
  Map<String, Propietario> propietariosById = const {},
}) {
  final search = query.normalizedSearch;

  final filtered = mascotas
      .where((m) => query.showInactive || m.estado)
      .where(
        (m) => query.propietarioId == null ||
            m.propietarioId == query.propietarioId,
      )
      .where(
        (m) => _matchesSearch(
          m,
          search,
          propietariosById[m.propietarioId],
        ),
      )
      .toList()
    ..sort(
      (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
    );

  final totalItems = filtered.length;
  final totalPages =
      totalItems == 0 ? 0 : (totalItems / query.pageSize).ceil();
  final effectivePage =
      totalPages == 0 ? 1 : query.page.clamp(1, totalPages);
  final start = (effectivePage - 1) * query.pageSize;
  final end = (start + query.pageSize).clamp(0, totalItems);

  return PagedMascotas(
    items: start >= totalItems ? const [] : filtered.sublist(start, end),
    totalItems: totalItems,
    page: effectivePage,
    pageSize: query.pageSize,
    totalPages: totalPages,
    exactIdMatch: _findExactIdMatch(filtered, search),
  );
}

bool _matchesSearch(
  Mascota mascota,
  String search,
  Propietario? propietario,
) {
  if (search.length < minMascotaSearchLength) return true;

  if (mascota.nombre.toLowerCase().contains(search)) return true;

  final id = mascota.id.toLowerCase();
  if (id == search || id.startsWith(search)) return true;

  if (propietario != null) {
    final nombre = propietario.nombre.toLowerCase();
    final apellido = propietario.apellido.toLowerCase();
    if (nombre.contains(search)) return true;
    if (apellido.contains(search)) return true;
    if ('$nombre $apellido'.contains(search)) return true;
  }

  return false;
}

Mascota? _findExactIdMatch(List<Mascota> mascotas, String search) {
  if (search.length < minMascotaSearchLength) return null;
  for (final mascota in mascotas) {
    if (mascota.id.toLowerCase() == search) return mascota;
  }
  return null;
}
