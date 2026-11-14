import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/widgets/vete_chip.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta_estado.dart';
import 'package:veteproyecto/features/consultas/domain/entities/tipo_evento.dart';
import 'package:veteproyecto/features/consultas/presentation/widgets/timeline_entry_card.dart';

import '../../../../helpers/widget_test_helpers.dart';

Consulta _makeConsulta({
  String id = 'test-1',
  String mascotaId = 'mascota-1',
  ConsultaEstado estado = ConsultaEstado.pendiente,
  String motivo = 'Vacuna anual',
  String veterinario = 'Dr. Smith',
  TipoEvento tipoEvento = TipoEvento.consultaGeneral,
  String? nombreVacuna,
  DateTime? fechaVencimientoVacuna,
}) {
  return Consulta(
    id: id,
    mascotaId: mascotaId,
    fechaConsulta: DateTime(2026, 8, 6),
    motivo: motivo,
    veterinario: veterinario,
    adjuntos: const [],
    estado: estado,
    activa: true,
    fechaAlta: DateTime(2026, 8, 6),
    tipoEvento: tipoEvento,
    nombreVacuna: nombreVacuna,
    fechaVencimientoVacuna: fechaVencimientoVacuna,
  );
}

void main() {
  group('TimelineEntryCard', () {
    testWidgets(
      'should render consulta with estado Pendiente and warning chip',
      (tester) async {
        final consulta = _makeConsulta(estado: ConsultaEstado.pendiente);

        await tester.pumpWidget(
          wrapWithMaterialApp(
            TimelineEntryCard(consulta: consulta, onTap: () {}),
          ),
        );

        expect(find.text(consulta.motivo), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is VeteChip && w.type == ChipType.warning,
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'should render consulta with estado En Curso and info chip',
      (tester) async {
        final consulta = _makeConsulta(estado: ConsultaEstado.enCurso);

        await tester.pumpWidget(
          wrapWithMaterialApp(
            TimelineEntryCard(consulta: consulta, onTap: () {}),
          ),
        );

        expect(find.text(consulta.motivo), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is VeteChip && w.type == ChipType.info,
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'should render consulta with estado Finalizada and success chip',
      (tester) async {
        final consulta = _makeConsulta(estado: ConsultaEstado.finalizada);

        await tester.pumpWidget(
          wrapWithMaterialApp(
            TimelineEntryCard(consulta: consulta, onTap: () {}),
          ),
        );

        expect(find.text(consulta.motivo), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is VeteChip && w.type == ChipType.success,
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'should render tipo evento badge for vacunacion (REQ-021)',
      (tester) async {
        final consulta =
            _makeConsulta(tipoEvento: TipoEvento.vacunacion);

        await tester.pumpWidget(
          wrapWithMaterialApp(
            TimelineEntryCard(consulta: consulta, onTap: () {}),
          ),
        );

        expect(find.text('Vacunación'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is VeteChip && w.type == ChipType.warning,
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'should render Consulta General badge by default',
      (tester) async {
        final consulta = _makeConsulta();

        await tester.pumpWidget(
          wrapWithMaterialApp(
            TimelineEntryCard(consulta: consulta, onTap: () {}),
          ),
        );

        expect(find.text('Consulta General'), findsOneWidget);
      },
    );

    testWidgets(
      'should show nombreVacuna instead of motivo for vacunacion (REQ-045)',
      (tester) async {
        final consulta = _makeConsulta(
          tipoEvento: TipoEvento.vacunacion,
          motivo: 'Control anual',
          nombreVacuna: 'Rabia',
        );

        await tester.pumpWidget(
          wrapWithMaterialApp(
            TimelineEntryCard(consulta: consulta, onTap: () {}),
          ),
        );

        expect(find.text('Rabia'), findsOneWidget);
        expect(find.text('Control anual'), findsNothing);
      },
    );

    testWidgets(
      'should fall back to motivo when nombreVacuna is blank',
      (tester) async {
        final consulta = _makeConsulta(
          tipoEvento: TipoEvento.vacunacion,
          motivo: 'Antirrábica',
          nombreVacuna: '   ',
        );

        await tester.pumpWidget(
          wrapWithMaterialApp(
            TimelineEntryCard(consulta: consulta, onTap: () {}),
          ),
        );

        expect(find.text('Antirrábica'), findsOneWidget);
      },
    );

    testWidgets(
      'should show estado de dosis for vacunacion (REQ-045)',
      (tester) async {
        final consulta = _makeConsulta(
          tipoEvento: TipoEvento.vacunacion,
          nombreVacuna: 'Rabia',
          fechaVencimientoVacuna: DateTime(2026, 8, 20),
        );

        await tester.pumpWidget(
          wrapWithMaterialApp(
            TimelineEntryCard(
              consulta: consulta,
              now: DateTime(2026, 8, 6),
              onTap: () {},
            ),
          ),
        );

        expect(find.text('Próxima'), findsOneWidget);
      },
    );

    testWidgets(
      'should mark vencida dose for vacunacion',
      (tester) async {
        final consulta = _makeConsulta(
          tipoEvento: TipoEvento.vacunacion,
          nombreVacuna: 'Rabia',
          fechaVencimientoVacuna: DateTime(2026, 7, 1),
        );

        await tester.pumpWidget(
          wrapWithMaterialApp(
            TimelineEntryCard(
              consulta: consulta,
              now: DateTime(2026, 8, 6),
              onTap: () {},
            ),
          ),
        );

        expect(find.text('Vencida'), findsOneWidget);
      },
    );

    testWidgets(
      'should not show estado de dosis for non-vacunacion events',
      (tester) async {
        final consulta = _makeConsulta(
          tipoEvento: TipoEvento.consultaGeneral,
          fechaVencimientoVacuna: DateTime(2026, 8, 20),
        );

        await tester.pumpWidget(
          wrapWithMaterialApp(
            TimelineEntryCard(
              consulta: consulta,
              now: DateTime(2026, 8, 6),
              onTap: () {},
            ),
          ),
        );

        expect(find.text('Próxima'), findsNothing);
        expect(find.text('Sin fecha'), findsNothing);
      },
    );
  });
}
