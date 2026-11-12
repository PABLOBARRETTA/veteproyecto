# Apply Progress: Gestión de Turnos v2

**Change**: `gestion-turnos-v2`
**Mode**: Standard (sin Strict TDD: no hay `strict_tdd` configurado)
**Slices aplicadas**: PR 1 — Phase 1 (Dominio) · PR 2 — Phase 2 (Persistencia y providers) · PR 3 — Phase 3 (Desparasitación)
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

## Verification

- `flutter analyze lib/features/recordatorios lib/core/database/isar_database.dart test/features/recordatorios` → sin issues nuevos; persiste el `avoid_print` preexistente de `isar_database.dart:25`.
- `flutter test test/features/recordatorios` → 70 tests, todos en verde.
- `flutter test test/features/consultas/domain/entities/consulta_test.dart test/features/consultas/data/models/consulta_collection_test.dart` → 16 tests, sin regresiones.
- `flutter analyze lib/features/consultas test/features/consultas` → sin issues.
- `flutter test test/features/consultas test/features/recordatorios` → 180 tests, todos en verde (incluye 61 del alcance directo de PR 3).

## Deviations from Design

- **3.1 adelantado a PR 1**: `CalcularAlertasUseCase` consume `Consulta.fechaVencimientoDesparasitacion` (REQ-009). Sin el campo en la entidad, el slice no compila. Solo se adelantó entidad + `copyWith`; serialización Hive, DAO y formulario siguen en PR 3.
- **Campos extra en `Alerta`**: se agregaron `mascotaNombre` y `propietarioNombre` para que la bandeja (PR 4) muestre tipo, mascota y propietario sin re-consultar DAOs. Extiende aditivamente el contrato del design.
- **`AbrirWhatsAppUseCase` con launcher inyectable**: el dominio no depende de `url_launcher`. La integración con `launchUrl(..., externalApplication)` queda para PR 5 (task 5.3), manteniendo el use case testeable sin plugins.
- **Provider ensambla mascotas/propietarios vía repositorios** en lugar de DAOs crudos: evita duplicar el mapeo collection→entity que ya exponen `MascotasRepository.getAll()` y `PropietariosRepository.getAll()`. Mismo resultado que el data flow del design.
- **`alertasProvider` consulta turnos siempre**, incluso si `turnosActivos` es `false`; el filtro por flags queda en el use case puro. Es una lectura extra acotada a la ventana máxima, sin impacto funcional.

## Issues Found

- Ninguno bloqueante.

## Remaining Tasks

- [ ] Phase 4: bandeja, configuración, rutas y badge (PR 4).
- [ ] Phase 5: integración en detalle de turno, `url_launcher` y verificación global (PR 5).

## Workload / PR Boundary

- Mode: chained PR slice (PR 3 de 5).
- Current work unit: REQ-011 de punta a punta (collection/adapter, DAO, notifier, formulario, soft-lock y tests).
- Boundary: empieza en `ConsultaCollection` y termina en `ConsultaFormPage`; no incluye bandeja, rutas, badge ni `url_launcher`.
- Estimated review budget impact: ~250 líneas netas (persistencia + formulario + tests), dentro del slice previsto.
- Chain strategy: `pending` en `05-tasks.md`; este slice no crea ramas ni PR.

## Status

16/26 tasks complete (Phase 1 + Phase 2 + Phase 3). Listo para PR 4 o para verificación del slice.
