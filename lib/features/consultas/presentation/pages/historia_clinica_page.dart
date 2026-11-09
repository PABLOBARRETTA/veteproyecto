import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:veteproyecto/core/ui/tokens/tokens.dart';
import 'package:veteproyecto/core/ui/widgets/vete_app_bar.dart';
import 'package:veteproyecto/features/consultas/application/providers/consultas_provider.dart';
import 'package:veteproyecto/features/consultas/domain/entities/consulta.dart';
import 'package:veteproyecto/features/consultas/presentation/pages/consulta_detail_page.dart';
import 'package:veteproyecto/features/consultas/presentation/widgets/timeline_entry_card.dart';

class HistoriaClinicaPage extends ConsumerWidget {
  final String mascotaId;
  final String? mascotaNombre;

  const HistoriaClinicaPage({
    super.key,
    required this.mascotaId,
    this.mascotaNombre,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consultasAsync = ref.watch(consultasByMascotaProvider(mascotaId));

    return Scaffold(
      appBar: VeteAppBar(
        title: mascotaNombre != null
            ? 'Historia Clínica - $mascotaNombre'
            : 'Historia Clínica',
      ),
      body: consultasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (consultas) {
          final sorted = List<Consulta>.from(consultas)
            ..sort((a, b) => b.fechaConsulta.compareTo(a.fechaConsulta));

          return sorted.isEmpty
              ? const _EmptyState()
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(VeteSpacing.lg),
                  itemCount: sorted.length,
                  itemBuilder: (context, i) => TimelineEntryCard(
                    consulta: sorted[i],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ConsultaDetailPage(consultaId: sorted[i].id),
                        ),
                      );
                    },
                  ),
                );
        },
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('fab_nueva_consulta'),
        onPressed: () => context.push('/consultas/nueva', extra: mascotaId),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.medical_services_outlined, size: 64),
          SizedBox(height: VeteSpacing.lg),
          Text('No hay consultas registradas'),
        ],
      ),
    );
  }
}
