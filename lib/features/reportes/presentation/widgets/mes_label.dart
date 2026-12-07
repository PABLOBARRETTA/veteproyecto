/// Etiquetas cortas de mes en español, sin depender de `initializeDateFormatting`.
///
/// Hace deterministas los tests de gráficos (design, UI Design).
const List<String> mesesCortos = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// Devuelve la etiqueta corta (`ene`…`dic`) del mes de [mes].
String mesLabel(DateTime mes) => mesesCortos[mes.month - 1];
