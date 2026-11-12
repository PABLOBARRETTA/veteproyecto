# Design: Gestión de Turnos v2 — Recordatorios y Alertas Sanitarias

**Change**: `gestion-turnos-v2`
**Basado en**: `02-proposal.md`, `03-spec.md`
**Fecha**: 2026-11-11

## Technical Approach

Feature nuevo `lib/features/recordatorios/` con las mismas capas del proyecto (domain → data → infrastructure → application → presentation). El cálculo de alertas es puro y en memoria: `CalcularAlertasUseCase` recibe turnos, consultas, mascotas, propietarios, configuración y claves ya enviadas, y devuelve `List<Alerta>`. Un provider ensambla esas entradas desde los DAOs Hive existentes. El envío abre `https://wa.me/...` con `url_launcher`; si `launchUrl` devuelve `true`, la alerta se marca gestionada en una caja Hive nueva. Sin backend, scheduler ni streams: recálculo por invalidación explícita (patrón `invalidateTurnosProviders`).

## Architecture Decisions

| Decisión | Alternativas | Elección y rationale |
|----------|--------------|----------------------|
| Persistencia de recordatorios | Caja tipada con adaptador / dos cajas | Una `Box<Map>('recordatorios')` con claves namespaced `config` y `enviado:{clave}`: sin adaptadores nuevos y reutiliza el patrón `Box<Map>` de consultas |
| Motor de cálculo | Servicio con I/O directo / stream Hive | Use case puro + provider que arma inputs: testeable sin Hive, sin acoplar dominio a persistencia |
| Recálculo reactivo | `box.watch()` / listeners globales | `FutureProvider.autoDispose` + helper `invalidateRecordatorios(ref.invalidate)` invocado tras mutaciones: mismo patrón que turnos/consultas (REQ-012) |
| Anti-duplicados | Flag en turno/consulta | Clave de negocio `tipo:entidadId:fechaEvento` en el log: reprogramar o revacunar cambia la fecha y genera nueva alerta (REQ-006) |
| Éxito del envío | `canLaunchUrl` previo | Solo `launchUrl(mode: externalApplication) == true`; `canLaunchUrl` no es fiable en Web. Nunca se afirma entrega (REQ-004) |
| Teléfono | Sin inferencia (E.164 estricto) / inferir país arbitrario | Normalización AR explícita: quitar no-dígitos, `00`, `54`, `9`, `0` troncal y `15` móvil; anteponer `549`; validar `^549\d{10}$`. No-AR E.164 válidos se conservan intactos. Si no queda enrutable, acción deshabilitada con motivo (REQ-005) |
| Fecha de desparasitación | Campo requerido / string | `DateTime?` nullable con `@HiveField(20)` + `fromMap` tolerante: retrocompatible con registros legacy (REQ-011) |

## Data Flow

```
openHiveDatabase() ──> box 'recordatorios'
TurnosDao.getByRangoFecha(now, now+maxVentana) ─┐
ConsultasDao.getAllActivas()                    ├─> alertasProvider
MascotasDao.getAllActiveMascotas()              │   (CalcularAlertasUseCase puro)
PropietariosDao.getAllActivePropietarios()      │
RecordatoriosDao.getConfig()/getEnviados() ─────┘
        │
        ▼
RecordatoriosPage / Badge  ──watch──> alertasProvider (orden fechaEvento asc)
        │ tap "Enviar por WhatsApp"
        ▼
WhatsAppLinkBuilder(normaliza) → launchUrl(wa.me)
        │ true                     │ false
        ▼                          ▼
MarcarGestionadaUseCase      SnackBar error, sigue pendiente
        │ upsert clave en caja
        ▼
invalidateRecordatorios → lista y badge se actualizan
```

## File Changes

| File | Action | Description |
|------|--------|-------------|
| `lib/features/recordatorios/domain/entities/{alerta,tipo_alerta,configuracion_recordatorios}.dart` | Create | Modelo de alerta, enum de tipo y configuración validada |
| `lib/features/recordatorios/domain/usecases/{calcular_alertas,normalizar_telefono,construir_mensaje,marcar_alerta_gestionada,abrir_whatsapp}_usecase.dart` | Create | Cálculo, normalización, mensajes, registro y apertura |
| `lib/features/recordatorios/domain/repositories/i_recordatorios_repository.dart` | Create | Contrato de config + log de enviados |
| `lib/features/recordatorios/data/models/recordatorio_envio_collection.dart` | Create | Serialización Map del registro |
| `lib/features/recordatorios/infrastructure/{persistence/recordatorios_dao,repositories/recordatorios_repository_impl}.dart` | Create | DAO sobre `Box<Map>` y repositorio |
| `lib/features/recordatorios/application/providers/recordatorios_provider.dart` | Create | DAO/repo, `configuracionProvider`, `alertasProvider`, `badgeCountProvider`, invalidación |
| `lib/features/recordatorios/presentation/pages/{recordatorios_page,configuracion_recordatorios_page}.dart` | Create | Bandeja con filtros + configuración |
| `lib/features/recordatorios/presentation/widgets/alerta_card.dart` | Create | Ítem con acción WhatsApp/Reenviar |
| `lib/core/database/isar_database.dart` | Modify | `Hive.openBox<Map>('recordatorios')` |
| `lib/core/router/app_router.dart` | Modify | Rutas `/recordatorios`, `/recordatorios/configuracion` y destino con `Badge` |
| `lib/features/consultas/domain/entities/consulta.dart` | Modify | `fechaVencimientoDesparasitacion` + `copyWith` con clear flag |
| `lib/features/consultas/data/models/consulta_collection.dart` | Modify | `@HiveField(20)` + `toMap/fromMap/fromEntity/toEntity` |
| `lib/features/consultas/infrastructure/persistence/consultas_dao.dart` | Modify | Incluir el campo en la reconstrucción de `softDelete` (se perdería) |
| `lib/features/consultas/application/state/consulta_form_notifier.dart` | Modify | Estado + update + limpieza al cambiar `tipoEvento` |
| `lib/features/consultas/domain/extensions/consulta_status_x.dart` | Modify | Bloquear el campo cuando `finalizada` |
| `lib/features/consultas/presentation/pages/consulta_form_page.dart` | Modify | Date picker en bloque desparasitación + validación `> fechaConsulta` |
| `lib/features/turnos/presentation/pages/turno_detail_page.dart` | Modify | Botón "Recordar por WhatsApp" (REQ-007) + invalidar recordatorios |
| `lib/features/turnos/presentation/pages/turno_form_page.dart`, `consulta_form_page.dart` | Modify | Invalidar `alertasProvider` tras crear/editar/reprogramar |
| `pubspec.yaml` | Modify | `url_launcher` |
| `test/features/recordatorios/**` | Create | Unit, DAO, provider y widget |

## Interfaces / Contracts

```dart
enum TipoAlerta { turno, vacunacion, desparasitacion }

class Alerta {
  final String clave;          // '{tipo}:{entidadId}:{fechaEvento ISO}'
  final TipoAlerta tipo;
  final String mascotaId;
  final String propietarioId;
  final DateTime fechaEvento;
  final String motivo;
  final bool vencida;          // fechaEvento < now
  final String telefonoRaw;
}

class ConfiguracionRecordatorios {
  final int anticipacionTurnosHoras;      // default 48, válido 1..720
  final int anticipacionSanitariasDias;   // default 30, válido 1..365
  final bool turnosActivos, sanitariasActivas;
}

class CalcularAlertasUseCase {
  List<Alerta> call({
    required List<Turno> turnos,
    required List<Consulta> consultas,
    required Map<String, Mascota> mascotas,
    required Map<String, Propietario> propietarios,
    required ConfiguracionRecordatorios config,
    required Set<String> clavesEnviadas,
    required DateTime now,
  });
}

class AbrirWhatsAppUseCase {
  /// true = lanzado; false = fallo. Nunca afirma entrega.
  Future<bool> call(Alerta alerta);
}

class NormalizarTelefonoUseCase {
  /// AR: quita no-dígitos, `00`, `54`, `9`, `0` troncal y `15` móvil;
  /// antepone `549` y valida `^549\d{10}$`.
  /// No-AR E.164 válido: se devuelve intacto. No enrutable: `null`.
  String? call(String raw);
}

final alertasProvider = FutureProvider.autoDispose<List<Alerta>>(...);
final badgeCountProvider = Provider.autoDispose<int>(...);
void invalidateRecordatorios(void Function(ProviderOrFamily) invalidate);
```

## Testing Strategy

| Layer | Qué probar | Approach |
|-------|-----------|----------|
| Unit | Ventanas, exclusión de estados/vencidos/bajas, vacuna/desparasitación máxima, clave y reprogramación, normalización y mensajes | Use cases puros con datos en memoria (`mocktail`/fakes) |
| Unit | Config inválida conserva valor; log anti-duplicado; `fromMap` legacy sin campo | DAO sobre caja Hive temporal |
| Widget | Bandeja, filtros, badge, estado vacío, botón deshabilitado sin teléfono, error de apertura | `ProviderScope` con overrides + `wrapWithMaterialApp` |
| Integration | Alta de consulta de desparasitación alimenta alerta; marcar gestionada baja badge | Cajas Hive sembradas |

## Migration / Rollout

No migration required. Todo aditivo: feature nueva, caja nueva y campo nullable. Rebanadas: (1) dominio + tests, (2) persistencia + providers, (3) REQ-011 en consultas, (4) UI/bandeja/router, (5) acción en detalle de turno. Rollback por commit sin pérdida de datos.

## Open Questions

- [x] Teléfonos: resuelto por la regla AR de REQ-005 — se normalizan formatos locales e internacionales a `549` + 10 dígitos; los no-AR E.164 válidos se conservan intactos.
