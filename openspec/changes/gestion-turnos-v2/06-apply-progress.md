# Apply Progress: Gestión de Turnos v2

**Change**: `gestion-turnos-v2`
**Mode**: Standard (sin Strict TDD: no hay `strict_tdd` configurado)
**Slices aplicadas**: PR 1 — Phase 1 (Dominio) · PR 2 — Phase 2 (Persistencia y providers) · PR 3 — Phase 3 (Desparasitación) · PR 4 — Phase 4 (Bandeja, configuración, rutas y badge) · PR 5 parcial (integración: detalle de turno e invalidación)
**Fecha**: 2026-11-11 / 2026-11-12

## Completed Tasks

- [x] 1.1 Entidades `Alerta`, `TipoAlerta`, `ConfiguracionRecordatorios` + `IRecordatoriosRepository`.
- [x] 1.2 `CalcularAlertasUseCase` (ventanas, exclusiones, máxima vacuna/desparasitación, claves anti-duplicado, orden por fecha).
- [x] 1.3 `NormalizarTelefonoUseCase` con regla AR y `validarTelefono()`.
- [x] 1.4 `ConstruirMensajeUseCase`, `MarcarAlertaGestionadaUseCase`, `AbrirWhatsAppUseCase`.
- [x] 1.5 Tests unitarios REQ-001/002/005/006/008/009/010, incluida la tabla AR.
- [x] 3.1 `fechaVencimientoDesparasitacion` nullable + `copyWith` con clear flag en `Consulta` (adelantado por dependencia de compilación).
- [x] 2.1 `Box<Map>('recordatorios')` abierta en `openHiveDatabase()`.
- [x] 2.2 `RecordatorioEnvioCollection` + `RecordatoriosDao` (`getConfig`, `upsertConfig`, `getEnviados`, `upsert`).
- [x] 2.3 `RecordatoriosRepositoryImpl` con defaults 48 h / 30 días e ignorado de config inválida.
- [x] 2.4 `recordatorios_provider.dart` con `alertasProvider`, `badgeCountProvider`, `configuracionProvider` e `invalidateRecordatorios`.
- [x] 2.5 Tests de DAO, repositorio y provider sobre cajas Hive temporales.
- [x] 3.2 `@HiveField(20)` + `toMap/fromMap/fromEntity/toEntity` tolerante a legacy en `ConsultaCollection`.
- [x] 3.3 `fechaVencimientoDesparasitacion` preservada en la reconstrucción de `ConsultasDao.softDelete`.
- [x] 3.4 `ConsultaFormNotifier`: campo + set/clear + limpieza al cambiar tipo y bloqueo si `finalizada`.
- [x] 3.5 Date picker de refuerzo y validación `> fechaConsulta` (solo `desparasitacion`).
- [x] 3.6 Tests de alta, validación, cambio de tipo y `fromMap` legacy (REQ-011).
- [x] 4.1 `AlertaCard` con tipo, mascota, propietario, fecha, motivo, chip de vencida y acción WhatsApp.
- [x] 4.2 `RecordatoriosPage` con orden por fecha, filtros (todas/turnos/sanitarias), estado vacío y acción WhatsApp.
- [x] 4.3 `ConfiguracionRecordatoriosPage` con rangos 1..720 h / 1..365 días, switches por tipo y persistencia.
- [x] 4.4 Rutas `/recordatorios` y `/recordatorios/configuracion`, `HomeShell` reactivo con `Badge`.
- [x] 4.5 Tests de widget de tarjeta, bandeja, configuración, badge y navegación.
- [x] 5.1 Acción "Recordar por WhatsApp" en el detalle de turnos `pendiente`/`confirmado`, construyendo la misma `Alerta` (clave `turno:{id}:{fecha}`) y bloqueándola con motivo visible si el teléfono no es enrutable (REQ-007/REQ-005).
- [x] 5.2 `invalidateRecordatorios` tras confirmar/cancelar/ausente/atendido/reprogramar turnos, crear/editar consultas y en la configuración (REQ-012).
- [x] 5.3 `url_launcher` con `LaunchMode.externalApplication`; la alerta se marca gestionada solo si el lanzamiento devuelve `true` (REQ-004), reutilizado por la bandeja y el detalle.

## Files Changed

| File | Action | What Was Done |
|------|--------|---------------|
| `lib/features/recordatorios/domain/entities/tipo_alerta.dart` | Created | Enum `TipoAlerta` + label/serialización. |
| `lib/features/recordatorios/domain/entities/alerta.dart` | Created | Entidad inmutable con clave de negocio, datos de mascota/propietario y teléfono raw. |
| `lib/features/recordatorios/domain/entities/configuracion_recordatorios.dart` | Created | Defaults 48 h / 30 días, rangos válidos y `copyWith`. |
| `lib/features/recordatorios/domain/repositories/i_recordatorios_repository.dart` | Created | Contrato de configuración y log de enviados. |
| `lib/features/recordatorios/domain/usecases/calcular_alertas_usecase.dart` | Created | Motor puro de alertas de turnos y sanitarias. |
| `lib/features/recordatorios/domain/usecases/normalizar_telefono_usecase.dart` | Created | Regla AR (`00` → `54` → `9` → `0` → `15` → `549`) + no-AR E.164 intacto. |
| `lib/features/recordatorios/domain/usecases/construir_mensaje_usecase.dart` | Created | Mensajes por tipo con mascota, propietario y fecha. |
| `lib/features/recordatorios/domain/usecases/marcar_alerta_gestionada_usecase.dart` | Created | Persiste la clave gestionada vía repositorio. |
| `lib/features/recordatorios/domain/usecases/abrir_whatsapp_usecase.dart` | Created | Construye `wa.me` y delega el lanzamiento externo en un `WhatsAppLauncher` inyectable. |
| `lib/features/consultas/domain/entities/consulta.dart` | Modified | Campo nullable `fechaVencimientoDesparasitacion`, factory y `copyWith` con clear flag. |
| `test/features/recordatorios/domain/entities/configuracion_recordatorios_test.dart` | Created | Validación de defaults y rangos. |
| `test/features/recordatorios/domain/usecases/calcular_alertas_usecase_test.dart` | Created | 22 tests de ventanas, exclusiones, máximos, anti-duplicado y orden. |
| `test/features/recordatorios/domain/usecases/normalizar_telefono_usecase_test.dart` | Created | Tabla AR + no-AR E.164 + inválidos. |
| `test/features/recordatorios/domain/usecases/construir_mensaje_usecase_test.dart` | Created | Mensajes por tipo. |
| `test/features/recordatorios/domain/usecases/marcar_alerta_gestionada_usecase_test.dart` | Created | Registro e idempotencia. |
| `test/features/recordatorios/domain/usecases/abrir_whatsapp_usecase_test.dart` | Created | URI, teléfono inválido y fallo del lanzador. |
| `lib/core/database/isar_database.dart` | Modified | Abre `Box<Map>('recordatorios')`. |
| `lib/features/recordatorios/data/models/recordatorio_envio_collection.dart` | Created | Serialización Map del log (`clave`, `enviadoEn`). |
| `lib/features/recordatorios/infrastructure/persistence/recordatorios_dao.dart` | Created | DAO sobre `Box<Map>` con claves `config` y `enviado:{clave}`. |
| `lib/features/recordatorios/infrastructure/repositories/recordatorios_repository_impl.dart` | Created | Defaults, validación de config y log de enviados. |
| `lib/features/recordatorios/application/providers/recordatorios_provider.dart` | Created | DAO/repo, `configuracionProvider`, `alertasProvider`, `badgeCountProvider`, `invalidateRecordatorios`. |
| `test/features/recordatorios/infrastructure/persistence/recordatorios_dao_test.dart` | Created | Config, defaults parciales y log anti-duplicado. |
| `test/features/recordatorios/infrastructure/repositories/recordatorios_repository_impl_test.dart` | Created | Defaults, config inválida conserva anterior y log. |
| `test/features/recordatorios/application/providers/recordatorios_provider_test.dart` | Created | Ventanas, badge, vacunación, invalidación y marcado como enviada. |
| `lib/features/consultas/data/models/consulta_collection.dart` | Modified | `@HiveField(20)`, `toMap/fromMap` tolerante a legacy y mapeo entity↔collection. |
| `lib/features/consultas/data/models/consulta_collection.g.dart` | Modified | Adapter lee/escribe el campo 20 (21 campos). |
| `lib/features/consultas/infrastructure/persistence/consultas_dao.dart` | Modified | `softDelete` preserva `fechaVencimientoDesparasitacion`. |
| `lib/features/consultas/domain/extensions/consulta_status_x.dart` | Modified | Campo bloqueado cuando `estado = finalizada`. |
| `lib/features/consultas/application/state/consulta_form_notifier.dart` | Modified | Estado + set/clear, limpieza real al cambiar tipo y bloqueo si finalizada. |
| `lib/features/consultas/presentation/pages/consulta_form_page.dart` | Modified | Date picker de refuerzo, validación `> fechaConsulta` y persistencia por tipo. |
| `test/features/consultas/data/models/consulta_collection_test.dart` | Modified | Serialización, `fromMap` legacy y roundtrip entity (REQ-011). |
| `test/features/consultas/domain/entities/consulta_test.dart` | Modified | `copyWith` con preservación y clear flag. |
| `test/features/consultas/application/state/consulta_form_notifier_test.dart` | Modified | Set/clear, limpieza por tipo y bloqueo finalizada. |
| `test/features/consultas/infrastructure/persistence/consultas_dao_test.dart` | Modified | `softDelete` conserva el refuerzo. |
| `test/features/consultas/presentation/pages/consulta_form_page_test.dart` | Modified | Visibilidad, alta, validación y cambio de tipo (REQ-011). |
| `lib/features/recordatorios/presentation/widgets/alerta_card.dart` | Created | Ítem con tipo, mascota, propietario, fecha, motivo, vencida y acción WhatsApp deshabilitada con motivo. |
| `lib/features/recordatorios/presentation/pages/recordatorios_page.dart` | Created | Bandeja con filtros, estado vacío, envío y marcado como gestionada con invalidación. |
| `lib/features/recordatorios/presentation/pages/configuracion_recordatorios_page.dart` | Created | Formulario con rangos validados, switches y guardado vía repositorio. |
| `lib/features/recordatorios/application/providers/recordatorios_provider.dart` | Modified | `whatsAppLauncherProvider`, `abrirWhatsAppUseCaseProvider` y `marcarAlertaGestionadaUseCaseProvider`. |
| `lib/core/router/app_router.dart` | Modified | Rutas de recordatorios, `HomeShell` como `ConsumerStatefulWidget` y `Badge` con pendientes. |
| `pubspec.yaml` / `pubspec.lock` | Modified | Dependencia `url_launcher` para el deep link de WhatsApp. |
| `test/features/recordatorios/presentation/widgets/alerta_card_test.dart` | Created | Render, vencida, teléfono inválido y callback. |
| `test/features/recordatorios/presentation/pages/recordatorios_page_test.dart` | Created | Vacío, filtros, teléfono inválido, fallo de apertura y éxito con registro. |
| `test/features/recordatorios/presentation/pages/configuracion_recordatorios_page_test.dart` | Created | Precarga, rango inválido y guardado de valores + switches. |
| `test/core/router/app_router_test.dart` | Modified | Rutas de recordatorios y badge/navegación desde el bottom nav. |
| `lib/features/turnos/presentation/pages/turno_detail_page.dart` | Modified | Acción "Recordar por WhatsApp" para `pendiente`/`confirmado`, validación de teléfono con motivo visible e invalidación de recordatorios tras cada mutación. |
| `lib/features/turnos/presentation/pages/turno_form_page.dart` | Modified | Invalida recordatorios al crear o reprogramar un turno. |
| `lib/features/turnos/presentation/pages/agenda_page.dart` | Modified | Invalida recordatorios al cancelar o marcar ausente desde la agenda. |
| `lib/features/consultas/presentation/pages/consulta_form_page.dart` | Modified | Invalida recordatorios al crear o editar una consulta. |

## Verification

- `flutter analyze lib/features/recordatorios lib/core/database/isar_database.dart test/features/recordatorios` → sin issues nuevos; persiste el `avoid_print` preexistente de `isar_database.dart:25`.
- `flutter test test/features/recordatorios` → 70 tests, todos en verde.
- `flutter test test/features/consultas/domain/entities/consulta_test.dart test/features/consultas/data/models/consulta_collection_test.dart` → 16 tests, sin regresiones.
- `flutter analyze lib/features/consultas test/features/consultas` → sin issues.
- `flutter test test/features/consultas test/features/recordatorios` → 180 tests, todos en verde (incluye 61 del alcance directo de PR 3).
- `flutter analyze lib/features/recordatorios lib/core/router test/features/recordatorios test/core/router` → sin issues.
- `flutter test test/features/recordatorios test/features/consultas test/core/router` → 200 tests, todos en verde (incluye 20 del alcance directo de PR 4).
- `flutter analyze lib/features/turnos lib/features/consultas lib/features/recordatorios` → sin issues.
- `flutter test test/features/turnos/presentation/pages/turno_detail_page_test.dart test/features/turnos/presentation/pages/turno_form_page_test.dart test/features/turnos/presentation/pages/agenda_page_test.dart test/features/consultas/presentation test/features/recordatorios` → 166 tests, todos en verde.

## Deviations from Design

- **3.1 adelantado a PR 1**: `CalcularAlertasUseCase` consume `Consulta.fechaVencimientoDesparasitacion` (REQ-009). Sin el campo en la entidad, el slice no compila. Solo se adelantó entidad + `copyWith`; serialización Hive, DAO y formulario siguen en PR 3.
- **Campos extra en `Alerta`**: se agregaron `mascotaNombre` y `propietarioNombre` para que la bandeja (PR 4) muestre tipo, mascota y propietario sin re-consultar DAOs. Extiende aditivamente el contrato del design.
- **`AbrirWhatsAppUseCase` con launcher inyectable**: el dominio no depende de `url_launcher`. La integración con `launchUrl(..., externalApplication)` queda para PR 5 (task 5.3), manteniendo el use case testeable sin plugins.
- **Provider ensambla mascotas/propietarios vía repositorios** en lugar de DAOs crudos: evita duplicar el mapeo collection→entity que ya exponen `MascotasRepository.getAll()` y `PropietariosRepository.getAll()`. Mismo resultado que el data flow del design.
- **`alertasProvider` consulta turnos siempre**, incluso si `turnosActivos` es `false`; el filtro por flags queda en el use case puro. Es una lectura extra acotada a la ventana máxima, sin impacto funcional.
- **`url_launcher` se integra en PR 4, no en PR 5**: la acción WhatsApp de la bandeja necesita un lanzador real, así que `whatsAppLauncherProvider` usa `launchUrl(..., externalApplication)` desde este slice. La task 5.3 queda cubierta para la bandeja; PR 5 conserva la acción en el detalle de turno, la invalidación en mutaciones y la verificación global.
- **`HomeShell` pasa a `ConsumerStatefulWidget`**: para observar `badgeCountProvider` y renderizar el `Badge` sin tocar el estado de navegación existente.
- **5.3 ya cubierto desde PR 4**: `whatsAppLauncherProvider` y la bandeja ya usaban `launchUrl(..., externalApplication)` y marcaban solo con resultado `true`. Este slice reutiliza ese contrato en el detalle; no se agregó una segunda integración.
- **Acción de detalle deshabilitada sin teléfono**: el detalle resuelve mascota y propietario vía providers y aplica la misma regla AR antes de habilitar el botón, mostrando el motivo visible (REQ-005).

## Issues Found

- Ninguno bloqueante.

## Remaining Tasks

- [ ] 5.4 Tests de integración: consulta alimenta alerta; gestionar baja badge.
- [ ] 5.5 Ejecutar `flutter test` y `flutter analyze`; documentar la regla AR en el README.

## Workload / PR Boundary

- Mode: chained PR slice (PR 5 de 5, parcial 5.1–5.3).
- Current work unit: REQ-007/REQ-004/REQ-005/REQ-012 en integración (detalle de turno + invalidación).
- Boundary: empieza en `turno_detail_page.dart` y termina en `consulta_form_page.dart`; no incluye los tests de integración de 5.4 ni la verificación global/README de 5.5.
- Estimated review budget impact: ~120 líneas netas, dentro del slice previsto.
- Chain strategy: `pending` en `05-tasks.md`; este slice no crea ramas ni PR.

## Status

24/26 tasks complete (Phase 1 + Phase 2 + Phase 3 + Phase 4 + 5.1–5.3). Listo para 5.4–5.5 o verificación del slice.
