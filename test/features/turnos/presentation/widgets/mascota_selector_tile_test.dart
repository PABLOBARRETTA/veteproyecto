import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/enums.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/mascota_selector_tile.dart';

Widget _buildTile({Mascota? mascota, required VoidCallback onTap}) {
  return MaterialApp(
    home: Scaffold(
      body: MascotaSelectorTile(mascota: mascota, onTap: onTap),
    ),
  );
}

void main() {
  testWidgets('muestra placeholder cuando mascota es null', (tester) async {
    await tester.pumpWidget(_buildTile(onTap: () {}));
    expect(find.text('Seleccionar mascota'), findsOneWidget);
  });

  testWidgets('muestra nombre y especie cuando mascota no es null',
      (tester) async {
    final mascota = Mascota(
      id: 'm-1',
      nombre: 'Firulais',
      especie: Especie.perro,
      sexo: Sexo.macho,
      propietarioId: 'p-1',
      fechaAlta: DateTime(2026, 1, 1),
    );
    await tester.pumpWidget(_buildTile(mascota: mascota, onTap: () {}));
    expect(find.text('Firulais'), findsOneWidget);
    expect(find.text('Perro'), findsOneWidget);
  });

  testWidgets('tocar el tile invoca onTap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(_buildTile(onTap: () => tapped = true));
    await tester.tap(find.byKey(const Key('mascota_selector_tile')));
    expect(tapped, isTrue);
  });
}
