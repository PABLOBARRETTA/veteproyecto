import 'package:meta/meta.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/propietario.dart';

/// Tamaño de página por defecto para el listado de propietarios (REQ-007).
const int defaultPropietariosPageSize = 20;

/// Longitud mínima de búsqueda para ejecutar un filtro (REQ-005).
const int minPropietarioSearchLength = 2;

/// Criterios de listado de propietarios para la UI.
///
/// Agrupa búsqueda (REQ-005), toggle de inactivos (REQ-006) y paginación
/// (REQ-007).
@immutable
class PropietariosQuery {
  final String search;
  final bool showInactive;
  final int page;
  final int pageSize;

  const PropietariosQuery({
    this.search = '',
    this.showInactive = false,
    this.page = 1,
    this.pageSize = defaultPropietariosPageSize,
  });

  String get normalizedSearch => search.trim().toLowerCase();

  PropietariosQuery copyWith({
    String? search,
    bool? showInactive,
    int? page,
    int? pageSize,
  }) {
    return PropietariosQuery(
      search: search ?? this.search,
      showInactive: showInactive ?? this.showInactive,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PropietariosQuery &&
        other.search == search &&
        other.showInactive == showInactive &&
        other.page == page &&
        other.pageSize == pageSize;
  }

  @override
  int get hashCode => Object.hash(search, showInactive, page, pageSize);
}

/// Resultado paginado de un listado de propietarios.
@immutable
class PagedPropietarios {
  final List<Propietario> items;
  final int totalItems;
  final int page;
  final int pageSize;
  final int totalPages;

  const PagedPropietarios({
    required this.items,
    required this.totalItems,
    required this.page,
    required this.pageSize,
    required this.totalPages,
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
PagedPropietarios queryPropietarios({
  required List<Propietario> propietarios,
  required PropietariosQuery query,
}) {
  final search = query.normalizedSearch;

  final filtered = propietarios
      .where((p) => query.showInactive || p.estado)
      .where((p) => _matchesSearch(p, search))
      .toList()
    ..sort(_compare);

  final totalItems = filtered.length;
  final totalPages =
      totalItems == 0 ? 0 : (totalItems / query.pageSize).ceil();
  final effectivePage =
      totalPages == 0 ? 1 : query.page.clamp(1, totalPages);
  final start = (effectivePage - 1) * query.pageSize;
  final end = (start + query.pageSize).clamp(0, totalItems);

  return PagedPropietarios(
    items: start >= totalItems ? const [] : filtered.sublist(start, end),
    totalItems: totalItems,
    page: effectivePage,
    pageSize: query.pageSize,
    totalPages: totalPages,
  );
}

bool _matchesSearch(Propietario propietario, String search) {
  if (search.length < minPropietarioSearchLength) return true;

  if (propietario.nombre.toLowerCase().contains(search)) return true;
  if (propietario.apellido.toLowerCase().contains(search)) return true;

  final dni = propietario.dni?.toLowerCase();
  if (dni != null && dni.contains(search)) return true;

  return false;
}

int _compare(Propietario a, Propietario b) {
  final byApellido =
      a.apellido.toLowerCase().compareTo(b.apellido.toLowerCase());
  if (byApellido != 0) return byApellido;
  return a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
}
