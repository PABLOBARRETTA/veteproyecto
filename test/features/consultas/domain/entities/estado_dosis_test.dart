import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/tokens/vete_colors.dart';
import 'package:veteproyecto/features/consultas/domain/entities/estado_dosis.dart';
import 'package:veteproyecto/features/consultas/presentation/extensions/estado_dosis_x.dart';

void main() {
  group('EstadoDosis', () {
    test('debe devolver el label correcto para cada estado', () {
      expect(EstadoDosis.alDia.label, 'Al día');
      expect(EstadoDosis.proxima.label, 'Próxima');
      expect(EstadoDosis.vencida.label, 'Vencida');
      expect(EstadoDosis.sinFecha.label, 'Sin fecha');
    });

    test('debe devolver el color correcto para cada estado', () {
      final colors = VeteColors.dark();

      expect(EstadoDosis.alDia.color(colors), colors.success);
      expect(EstadoDosis.proxima.color(colors), colors.warning);
      expect(EstadoDosis.vencida.color(colors), colors.error);
      expect(EstadoDosis.sinFecha.color(colors), colors.textSecondary);
    });
  });
}
