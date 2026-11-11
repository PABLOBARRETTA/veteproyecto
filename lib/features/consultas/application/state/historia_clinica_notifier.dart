import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';

/// Estado del timeline de historia clínica: paginación + filtros (REQ-023/024).
///
/// El notifier es UI state puro: los datos los empuja quien observa el
/// `FutureProvider` de consultas vía [HistoriaClinicaNotifier.updateConsultas],
/// preservando filtros y ajustando la página al rango válido.
class HistoriaClinicaState {
  /// Tamaño de página por defecto del timeline (REQ-023).
  static const int pageSize = 20;

  /// Consultas activas de la mascota (fuente externa).
  final List<Consulta> consultas;

  /// Filtro por tipo de evento (null = todos).
  final TipoEvento? filtroTipoEvento;

  /// Filtro por veterinario: texto parcial, case-insensitive (REQ-024).
  final String filtroVeterinario;

  /// Rango de fechas inclusivo (null = sin límite).
  final DateTime? fechaDesde;
  final DateTime? fechaHasta;

  /// Página actual, 1-based.
  final int currentPage;

  const HistoriaClinicaState({
    this.consultas = const [],
    this.filtroTipoEvento,
    this.filtroVeterinario = '',
    this.fechaDesde,
    this.fechaHasta,
    this.currentPage = 1,
  });

  /// True si hay al menos un filtro activo.
  bool get hasActiveFilters =>
      filtroTipoEvento != null ||
      filtroVeterinario.trim().isNotEmpty ||
      fechaDesde != null ||
      fechaHasta != null;

  /// Aplica los filtros combinables y ordena DESC por fecha de consulta.
  List<Consulta> get filteredConsultas {
    var result = List<Consulta>.from(consultas);

    if (filtroTipoEvento != null) {
      result = result.where((c) => c.tipoEvento == filtroTipoEvento).toList();
    }

    final veterinarioQuery = filtroVeterinario.trim().toLowerCase();
    if (veterinarioQuery.isNotEmpty) {
      result = result
          .where((c) => c.veterinario.toLowerCase().contains(veterinarioQuery))
          .toList();
    }

    if (fechaDesde != null) {
      final desde = _dateOnly(fechaDesde!);
      result = result
          .where((c) => !_dateOnly(c.fechaConsulta).isBefore(desde))
          .toList();
    }

    if (fechaHasta != null) {
      final hasta = _dateOnly(fechaHasta!);
      result = result
          .where((c) => !_dateOnly(c.fechaConsulta).isAfter(hasta))
          .toList();
    }

    result.sort((a, b) => b.fechaConsulta.compareTo(a.fechaConsulta));
    return result;
  }

  /// Total de páginas de los resultados filtrados (0 si no hay resultados).
  int get totalPages {
    final filtered = filteredConsultas;
    if (filtered.isEmpty) return 0;
    return (filtered.length / pageSize).ceil();
  }

  /// Subconjunto de eventos de la página actual (REQ-023).
  List<Consulta> get pageItems {
    final filtered = filteredConsultas;
    if (filtered.isEmpty) return const [];
    final start = (currentPage - 1) * pageSize;
    if (start >= filtered.length) return const [];
    final end = min(start + pageSize, filtered.length);
    return filtered.sublist(start, end);
  }

  /// Rango visible de la página actual, ej. '21-40 de 150'.
  String get rangoVisible {
    final filtered = filteredConsultas;
    if (filtered.isEmpty) return 'Sin eventos';
    final start = (currentPage - 1) * pageSize + 1;
    final end = start - 1 + pageItems.length;
    return '$start-$end de ${filtered.length}';
  }

  /// copyWith restringido a los campos no "limpiables": los filtros nullable
  /// (tipo, fechas) se setean/limpian solo vía los métodos del notifier que
  /// construyen el estado completo, evitando el patrón null-coalesce.
  HistoriaClinicaState copyWith({
    List<Consulta>? consultas,
    String? filtroVeterinario,
    int? currentPage,
  }) {
    return HistoriaClinicaState(
      consultas: consultas ?? this.consultas,
      filtroTipoEvento: filtroTipoEvento,
      filtroVeterinario: filtroVeterinario ?? this.filtroVeterinario,
      fechaDesde: fechaDesde,
      fechaHasta: fechaHasta,
      currentPage: currentPage ?? this.currentPage,
    );
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}

class HistoriaClinicaNotifier extends StateNotifier<HistoriaClinicaState> {
  HistoriaClinicaNotifier({List<Consulta> initialConsultas = const []})
      : super(HistoriaClinicaState(consultas: initialConsultas));

  /// Sincroniza los datos externos preservando filtros y ajustando la
  /// página al rango válido si los resultados se reducen (REQ-023:
  /// página fuera de rango).
  void updateConsultas(List<Consulta> nuevasConsultas) {
    final candidate = state.copyWith(consultas: nuevasConsultas);
    final totalPages = candidate.totalPages;
    final clampedPage = totalPages == 0 ? 1 : min(candidate.currentPage, totalPages);
    state = candidate.copyWith(currentPage: clampedPage);
  }

  /// Filtro por tipo de evento; null limpia el filtro.
  void updateFiltroTipoEvento(TipoEvento? tipo) {
    state = HistoriaClinicaState(
      consultas: state.consultas,
      filtroTipoEvento: tipo,
      filtroVeterinario: state.filtroVeterinario,
      fechaDesde: state.fechaDesde,
      fechaHasta: state.fechaHasta,
    );
  }

  /// Filtro por veterinario (parcial, case-insensitive); '' limpia.
  void updateFiltroVeterinario(String value) {
    state = state.copyWith(filtroVeterinario: value, currentPage: 1);
  }

  /// Fecha desde inclusiva; null limpia. Mantiene el resto de los filtros.
  void setFechaDesde(DateTime? desde) {
    state = HistoriaClinicaState(
      consultas: state.consultas,
      filtroTipoEvento: state.filtroTipoEvento,
      filtroVeterinario: state.filtroVeterinario,
      fechaDesde: desde,
      fechaHasta: state.fechaHasta,
    );
  }

  /// Fecha hasta inclusiva; null limpia. Mantiene el resto de los filtros.
  void setFechaHasta(DateTime? hasta) {
    state = HistoriaClinicaState(
      consultas: state.consultas,
      filtroTipoEvento: state.filtroTipoEvento,
      filtroVeterinario: state.filtroVeterinario,
      fechaDesde: state.fechaDesde,
      fechaHasta: hasta,
    );
  }

  void nextPage() {
    if (state.currentPage < state.totalPages) {
      state = state.copyWith(currentPage: state.currentPage + 1);
    }
  }

  void previousPage() {
    if (state.currentPage > 1) {
      state = state.copyWith(currentPage: state.currentPage - 1);
    }
  }

  /// Limpia todos los filtros (REQ-024: filtros limpiables).
  void clearFilters() {
    state = HistoriaClinicaState(consultas: state.consultas);
  }
}
