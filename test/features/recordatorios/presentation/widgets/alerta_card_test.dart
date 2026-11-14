import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/alerta.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/tipo_alerta.dart';
import 'package:veteproyecto/features/recordatorios/presentation/widgets/alerta_card.dart';

import '../../../../helpers/widget_test_helpers.dart';

Alerta _alerta({
  String clave = 'turno:t1:2026-11-12T10:30:00.000',
  TipoAlerta tipo = TipoAlerta.turno,
  DateTime? fecha,
  bool vencida = false,
  String telefono = '+54 9 11 1234-5678',
}) {
  return Alerta(
    clave: clave,
    tipo: tipo,
    mascotaId: 'm1',
    mascotaNombre: 'Luna',
    propietarioId: 'p1',
    propietarioNombre: 'Ana Pérez',
    fechaEvento: fecha ?? DateTime(2026, 11, 12, 10, 30),
    motivo: 'Control anual',
    vencida: vencida,
    telefonoRaw: telefono,
  );
}

void main() {
  testWidgets('muestra tipo, mascota, propietario, fecha y motivo (REQ-003)',
      (tester) async {
    await tester.pumpWidget(
      wrapWithMaterialApp(
        AlertaCard(alerta: _alerta(), onWhatsApp: () {}),
      ),
    );

    expect(find.text('Turno'), findsOneWidget);
    expect(find.text('Luna'), findsOneWidget);
    expect(find.text('Propietario: Ana Pérez'), findsOneWidget);
    expect(find.text('12/11/2026 10:30'), findsOneWidget);
    expect(find.text('Control anual'), findsOneWidget);
  });

  testWidgets('marca las alertas vencidas con un chip de error (REQ-008)',
      (tester) async {
    await tester.pumpWidget(
      wrapWithMaterialApp(
        AlertaCard(
          alerta: _alerta(
            tipo: TipoAlerta.vacunacion,
            vencida: true,
            fecha: DateTime(2026, 11, 1),
          ),
          onWhatsApp: () {},
        ),
      ),
    );

    expect(find.text('Vacunación'), findsOneWidget);
    expect(find.text('Vencida'), findsOneWidget);
    expect(find.text('01/11/2026'), findsOneWidget);
  });

  testWidgets('deshabilita WhatsApp y muestra el motivo si el teléfono es inválido (REQ-005)',
      (tester) async {
    const clave = 'turno:t2:2026-11-12T10:30:00.000';
    await tester.pumpWidget(
      wrapWithMaterialApp(
        AlertaCard(alerta: _alerta(clave: clave, telefono: 'abc'), onWhatsApp: () {}),
      ),
    );

    final boton = tester.widget<FilledButton>(
      find.byKey(const Key('btn_whatsapp_$clave')),
    );
    expect(boton.onPressed, isNull);
    expect(
      find.byKey(const Key('motivo_telefono_invalido_$clave')),
      findsOneWidget,
    );
  });

  testWidgets('invoca el callback cuando el teléfono es válido (REQ-004)',
      (tester) async {
    var enviado = false;
    const clave = 'turno:t3:2026-11-12T10:30:00.000';

    await tester.pumpWidget(
      wrapWithMaterialApp(
        AlertaCard(
          alerta: _alerta(clave: clave),
          onWhatsApp: () => enviado = true,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('btn_whatsapp_$clave')));
    await tester.pump();

    expect(enviado, isTrue);
  });
}
