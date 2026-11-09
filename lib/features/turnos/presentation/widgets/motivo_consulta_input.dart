import 'package:flutter/material.dart';

/// Campo presentacional de motivo de turno; valida mínimo 3 caracteres (invariante de [Turno.motivo]).
class MotivoConsultaInput extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String label;

  const MotivoConsultaInput({
    super.key,
    required this.controller,
    this.onChanged,
    this.label = 'Motivo',
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: const Key('motivo_consulta_input'),
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: (v) {
        final trimmed = (v ?? '').trim();
        if (trimmed.length < 3) return 'Mínimo 3 caracteres';
        return null;
      },
    );
  }
}
