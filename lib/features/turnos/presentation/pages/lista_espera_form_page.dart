import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/errors/error_formatter.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/features/mascotas/domain/entities/mascota.dart';
import 'package:veteproyecto/features/mascotas/presentation/providers/mascotas_provider.dart';
import 'package:veteproyecto/features/turnos/application/providers/turnos_provider.dart';
import 'package:veteproyecto/features/turnos/domain/entities/lista_espera_entry.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/mascota_selector_sheet.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/mascota_selector_tile.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/motivo_consulta_input.dart';
import 'package:veteproyecto/features/turnos/presentation/widgets/veterinario_dropdown.dart';

/// Página de alta/edición de una entrada en la lista de espera (REQ-005),
/// independiente de la cancelación de un turno.
class ListaEsperaFormPage extends ConsumerStatefulWidget {
  final ListaEsperaEntry? existingEntry;

  const ListaEsperaFormPage({super.key, this.existingEntry});

  @override
  ConsumerState<ListaEsperaFormPage> createState() =>
      _ListaEsperaFormPageState();
}

class _ListaEsperaFormPageState extends ConsumerState<ListaEsperaFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _motivoController;
  late final TextEditingController _observacionesController;
  late final bool _isEditMode;

  Mascota? _mascota;
  String? _veterinarioId;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final entry = widget.existingEntry;
    _isEditMode = entry != null;
    _motivoController = TextEditingController(text: entry?.motivo ?? '');
    _observacionesController =
        TextEditingController(text: entry?.observaciones ?? '');
    _veterinarioId = entry?.veterinarioId;
  }

  @override
  void dispose() {
    _motivoController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  Future<void> _abrirSelectorMascota() async {
    final mascotas = await ref.read(mascotasListProvider.future);
    if (!mounted) return;
    final seleccionada = await showModalBottomSheet<Mascota>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => MascotaSelectorSheet(mascotas: mascotas),
    );
    if (seleccionada != null) setState(() => _mascota = seleccionada);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final mascotaId = _mascota?.id ?? widget.existingEntry?.mascotaId;
    if (mascotaId == null) {
      setState(() => _errorMessage = 'Seleccioná una mascota');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final observaciones = _observacionesController.text.trim();

    try {
      final ListaEsperaEntry entry;
      if (_isEditMode) {
        entry = await ref.read(updateListaEsperaEntryUseCaseProvider).call(
              id: widget.existingEntry!.id,
              mascotaId: mascotaId,
              veterinarioId: _veterinarioId,
              motivo: _motivoController.text.trim(),
              observaciones: observaciones.isEmpty ? null : observaciones,
            );
      } else {
        entry = await ref.read(createListaEsperaEntryUseCaseProvider).call(
              mascotaId: mascotaId,
              veterinarioId: _veterinarioId,
              motivo: _motivoController.text.trim(),
              observaciones: observaciones.isEmpty ? null : observaciones,
            );
      }
      if (mounted) Navigator.of(context).pop(entry);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = ErrorFormatter.toUserMessage(e);
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mascotaMostrada = _mascota ??
        (_isEditMode
            ? ref
                .watch(mascotaByIdProvider(widget.existingEntry!.mascotaId))
                .value
            : null);

    return Scaffold(
      appBar: VeteAppBar(
        title: _isEditMode
            ? 'Editar entrada de lista de espera'
            : 'Agregar a lista de espera',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(VeteSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MascotaSelectorTile(
                mascota: mascotaMostrada,
                onTap: _abrirSelectorMascota,
              ),
              const SizedBox(height: VeteSpacing.lg),
              VeterinarioDropdown(
                value: _veterinarioId,
                onChanged: (v) => setState(() => _veterinarioId = v),
                permitirSinPreferencia: true,
              ),
              const SizedBox(height: VeteSpacing.lg),
              MotivoConsultaInput(controller: _motivoController),
              const SizedBox(height: VeteSpacing.lg),
              TextFormField(
                key: const Key('observaciones_input'),
                controller: _observacionesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Observaciones',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: VeteSpacing.lg),
                Text(
                  _errorMessage!,
                  key: const Key('lista_espera_form_error'),
                  style: const TextStyle(color: Colors.red),
                ),
              ],
              const SizedBox(height: VeteSpacing.lg),
              ElevatedButton(
                key: const Key('btn_guardar_lista_espera'),
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _isEditMode
                            ? 'Guardar cambios'
                            : 'Agregar a lista de espera',
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
