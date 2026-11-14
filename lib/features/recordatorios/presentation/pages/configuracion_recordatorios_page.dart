import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/features/recordatorios/application/providers/recordatorios_provider.dart';
import 'package:veteproyecto/features/recordatorios/domain/entities/configuracion_recordatorios.dart';

/// Configuración local de ventanas de anticipación y tipos activos (REQ-002).
///
/// Un valor fuera de rango no se guarda: el formulario lo rechaza y conserva el
/// último valor válido.
class ConfiguracionRecordatoriosPage extends ConsumerStatefulWidget {
  const ConfiguracionRecordatoriosPage({super.key});

  @override
  ConsumerState<ConfiguracionRecordatoriosPage> createState() =>
      _ConfiguracionRecordatoriosPageState();
}

class _ConfiguracionRecordatoriosPageState
    extends ConsumerState<ConfiguracionRecordatoriosPage> {
  final _formKey = GlobalKey<FormState>();
  final _turnosController = TextEditingController();
  final _sanitariasController = TextEditingController();

  bool _turnosActivos = true;
  bool _sanitariasActivas = true;
  bool _sembrado = false;
  bool _guardando = false;

  @override
  void dispose() {
    _turnosController.dispose();
    _sanitariasController.dispose();
    super.dispose();
  }

  void _sembrar(ConfiguracionRecordatorios config) {
    if (_sembrado) return;
    _sembrado = true;
    _turnosController.text = '${config.anticipacionTurnosHoras}';
    _sanitariasController.text = '${config.anticipacionSanitariasDias}';
    _turnosActivos = config.turnosActivos;
    _sanitariasActivas = config.sanitariasActivas;
  }

  String? _validarRango(int minimo, int maximo, String unidad, String? value) {
    final numero = int.tryParse((value ?? '').trim());
    if (numero == null) return 'Ingresá un número entero';
    if (numero < minimo || numero > maximo) {
      return 'Ingresá un valor entre $minimo y $maximo $unidad';
    }
    return null;
  }

  Future<void> _guardar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final config = ConfiguracionRecordatorios(
      anticipacionTurnosHoras: int.parse(_turnosController.text.trim()),
      anticipacionSanitariasDias:
          int.parse(_sanitariasController.text.trim()),
      turnosActivos: _turnosActivos,
      sanitariasActivas: _sanitariasActivas,
    );

    setState(() => _guardando = true);
    try {
      await ref
          .read(recordatoriosRepositoryProvider)
          .guardarConfiguracion(config);
      invalidateRecordatorios(ref.invalidate);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Configuración guardada')),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(configuracionProvider);

    return Scaffold(
      appBar: const VeteAppBar(title: 'Configuración'),
      body: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text('Error al cargar la configuración: $error'),
        ),
        data: (config) {
          _sembrar(config);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(VeteSpacing.lg),
              children: [
                Text(
                  'Avisos de turnos',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: VeteSpacing.sm),
                TextFormField(
                  key: const Key('campo_anticipacion_turnos'),
                  controller: _turnosController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Anticipación (horas)',
                    helperText:
                        'Entre ${ConfiguracionRecordatorios.anticipacionTurnosHorasMin} '
                        'y ${ConfiguracionRecordatorios.anticipacionTurnosHorasMax} horas',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _validarRango(
                    ConfiguracionRecordatorios.anticipacionTurnosHorasMin,
                    ConfiguracionRecordatorios.anticipacionTurnosHorasMax,
                    'horas',
                    value,
                  ),
                ),
                SwitchListTile(
                  key: const Key('switch_turnos'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Recordatorios de turnos activos'),
                  value: _turnosActivos,
                  onChanged: (value) =>
                      setState(() => _turnosActivos = value),
                ),
                const SizedBox(height: VeteSpacing.lg),
                Text(
                  'Avisos sanitarios',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: VeteSpacing.sm),
                TextFormField(
                  key: const Key('campo_anticipacion_sanitarias'),
                  controller: _sanitariasController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Anticipación (días)',
                    helperText:
                        'Entre ${ConfiguracionRecordatorios.anticipacionSanitariasDiasMin} '
                        'y ${ConfiguracionRecordatorios.anticipacionSanitariasDiasMax} días',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _validarRango(
                    ConfiguracionRecordatorios.anticipacionSanitariasDiasMin,
                    ConfiguracionRecordatorios.anticipacionSanitariasDiasMax,
                    'días',
                    value,
                  ),
                ),
                SwitchListTile(
                  key: const Key('switch_sanitarias'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Alertas sanitarias activas'),
                  value: _sanitariasActivas,
                  onChanged: (value) =>
                      setState(() => _sanitariasActivas = value),
                ),
                const SizedBox(height: VeteSpacing.xl),
                FilledButton(
                  key: const Key('btn_guardar_configuracion'),
                  onPressed: _guardando ? null : _guardar,
                  child: _guardando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Guardar'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
