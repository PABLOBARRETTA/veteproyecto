import 'package:meta/meta.dart';

@immutable
class VentaItem {
  final String medicamentoId;
  final int cantidad;

  const VentaItem({
    required this.medicamentoId,
    required this.cantidad,
  });

  Map<String, dynamic> toJson() => {
        'medicamento_id': medicamentoId,
        'cantidad': cantidad,
      };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VentaItem &&
        other.medicamentoId == medicamentoId &&
        other.cantidad == cantidad;
  }

  @override
  int get hashCode => Object.hash(medicamentoId, cantidad);

  @override
  String toString() =>
      'VentaItem(medicamentoId: $medicamentoId, cantidad: $cantidad)';
}
