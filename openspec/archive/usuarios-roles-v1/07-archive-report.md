# Archive Report: Usuarios y Roles v1

**Proyecto**: veteproyecto
**Change**: usuarios-roles-v1
**Fecha de Cierre**: 2026-11-17
**Artifact Store**: hybrid (OpenSpec file-based + Engram)
**Estado Final**: ✅ ARCHIVED — COMPLETADO Y VERIFICADO

---

## Resumen Ejecutivo

El cambio **usuarios-roles-v1** completó su ciclo SDD (propose → spec → design → tasks → apply en 7 slices → verify → archive). Se entregó autenticación local con sesión en memoria, bootstrap del primer Administrador, gestión de usuarios exclusiva del Administrador y una matriz de permisos que gobierna navegación, rutas y acciones visibles.

**Veredicto Final**: **PASS** — 0 CRITICAL, 0 WARNING, 1023/1023 tests verdes, 30/30 escenarios compliant, 44/44 tareas completas.

---

## 1. Alcance Implementado vs Planificado

| Componente | Planificado | Implementado | Status |
|------------|-------------|--------------|--------|
| `RolUsuario`, `Permiso`, `MatrizPermisos`, entidad `Usuario` | ✅ | ✅ | COMPLETE |
| `PasswordHasher` (salt 16B + SHA-256 ×20.000) | ✅ | ✅ | COMPLETE |
| Caja Hive `usuarios` (typeId 7), DAO y repositorio | ✅ | ✅ | COMPLETE |
| Login/logout, sesión en memoria y bootstrap | ✅ | ✅ | COMPLETE |
| Control "Cerrar sesión" en `HomeShell` | ⚙️ aditivo | ✅ | COMPLETE (REQ-062) |
| Guardas de ruta, `/sin-permisos` y nav filtrada | ✅ | ✅ | COMPLETE |
| Casos de uso de gestión (alta/edición/baja/reset/listado) | ✅ | ✅ | COMPLETE |
| UI de gestión de usuarios | ✅ | ✅ | COMPLETE |
| Enforcement en detalle de mascota/cliente y recordatorios | ✅ | ✅ | COMPLETE |
| Fallback "No tiene permisos para esta operación" | ⚙️ aditivo | ✅ | COMPLETE (REQ-094) |
| Revalidación de sesión en `AppLifecycleState.resumed` | ⚙️ aditivo | ✅ | COMPLETE (REQ-095) |

**Cobertura de Requisitos**: REQ-060..REQ-095 (14 REQs nuevos). 44/44 tareas (7 slices + cierre).

---

## 2. Veredicto de Verificación (2026-11-17)

**Modo**: Standard (Strict TDD no configurado; tests reales ejecutados)
**Veredicto**: **PASS** — 0 CRITICAL, 0 WARNING.

### 2.1 Evidencia de comandos

```text
flutter analyze (alcance del change)  → 0 warnings, 0 errors (5 infos preexistentes)
flutter analyze (proyecto)            → 0 errors, 3 warnings y 7 infos preexistentes
flutter test --reporter compact       → 1023/1023 passed
flutter test (subconjunto enfocado)   → 175/175 passed
```

No se ejecutó `flutter build`, según `AGENTS.md`.

### 2.2 Hallazgos resueltos

| Hallazgo | Resolución |
|----------|------------|
| REQ-082 mojibake en mensajes de dominio | UTF-8 corregido en crear/actualizar use cases y asserts |
| REQ-095 sin mecanismo ni test | `SesionNotifier.revalidarSesion()` + hook en `resumed`; 5 tests verdes |
| REQ-062 "Reinicio de la app" sin test | Test de sesión en memoria agregado |
| REQ-062 sin control de logout en UI | `IconButton` en `HomeShell` invoca `logout()`; test integrado de router |
| REQ-094 sin fallback con mensaje | `ejecutarConPermiso` re-lee el permiso, muestra SnackBar y no muta |
| REQ-093 caso literal `/propietarios/abc/editar` | Caso agregado a `usuarios_router_test.dart` |
| Tracking incompleto | 44/44 checkboxes marcados |

### 2.3 Sugerencias registradas (no bloqueantes)

- 5 lints `info` `use_super_parameters` en `usuario_exceptions.dart`, preexistentes.
- Deuda de analyze ajena al change: `pubspec.yaml` (hive), `vete_image_picker_test.dart`, `isar_database.dart`, `hive_database_turnos_test.dart`.
- `AppLifecycleState.resumed` es aditivo a `03-design.md`; queda documentado en `roles-permisos-spec.md` (REQ-095).

---

## 3. Delta Specs Sincronizados

| Dominio | Acción | Archivo main | Detalle |
|---------|--------|--------------|---------|
| `autenticacion-usuarios` | CREADA | `openspec/specs/autenticacion-usuarios-spec.md` | REQ-060..064 (5 requirements nuevos) |
| `gestion-usuarios` | CREADA | `openspec/specs/gestion-usuarios-spec.md` | REQ-080..084 (5 requirements nuevos) |
| `roles-permisos` | CREADA + MERGE | `openspec/specs/roles-permisos-spec.md` | REQ-090..095 (6 nuevos) + REQ-091/092/093 modificados de `dashboard-reportes-v1` |

**Fusión de `roles-permisos` pendiente de `dashboard-reportes-v1` — RESUELTA**:

| Requisito | Cambio incorporado |
|-----------|--------------------|
| REQ-091 | `reportesVer` en la matriz: Admin=Sí, Veterinario=Sí, Recepcionista=No (catálogo 28) |
| REQ-092 | Destino "Reportes" condicionado a `reportesVer`; orden Mascotas → Clientes → Agenda → Recordatorios → Reportes → Usuarios |
| REQ-093 | `/reportes` → `reportesVer` en el mapa de rutas |

La nota de sincronización en `openspec/specs/dashboard-reportes-spec.md` se actualizó para reflejar que la delta ya está fusionada.

---

## 4. Estructura de Archive

```
openspec/archive/usuarios-roles-v1/
├── 01-proposal.md        [PROPOSAL - Intención, alcance, riesgos y rollback]
├── 02-specs.md           [SPEC - REQ-060..095 en 3 capacidades, escenarios]
├── 03-design.md          [DESIGN - ADRs, flujo de datos, contratos y testing]
├── 04-tasks.md           [TASKS - 44 tareas en 7 slices + cierre, 44/44 completas]
├── 06-verify-report.md   [VERIFY - PASS, 1023/1023 tests, 30/30 escenarios]
└── 07-archive-report.md  [THIS FILE - Cierre y trazabilidad]
```

**Ubicación**: `openspec/archive/usuarios-roles-v1/`
**Nota**: no existe `05-apply-progress.md` ni `06-apply-progress.md`; el progreso de las 7 rebanadas quedó registrado en Engram (session summaries). Convención del proyecto: archive plano SIN prefijo de fecha, a diferencia del estándar del skill.

---

## 5. Trazabilidad Engram

| Artifact | Observation ID | Topic |
|----------|----------------|-------|
| Proposal | #21 | `sdd/usuarios-roles-v1/proposal` |
| Specs | #22 | Capacidades y matriz de permisos |
| Design | #23 | Router, sesión y layering |
| Tasks | #25 | 7 slices / PRs encadenados |
| Apply Slice 2 | #26 | Persistencia Hive |
| Apply Slice 3 | #28 | Autenticación y sesión |
| Apply Slice 4 | #30 | Guardas y navegación |
| Apply Slice 5 | #31 | Casos de uso de gestión |
| Verify (inicial) | #45 | Hallazgo REQ-095 |
| Fix críticos | #47 | REQ-082/095/062 |
| Verify final (PASS) | #48 | `sdd/usuarios-roles-v1/verify-report` |
| Fix gaps funcionales | #50 | Logout UI, REQ-094 y tracking |
| Archive report | #52 | `sdd/usuarios-roles-v1/archive-report` |

---

## 6. Checklist de Archive

- ✅ Todos los artefactos presentes (proposal, specs, design, tasks, verify-report)
- ✅ Veredicto de verificación confirmado (PASS, 0 CRITICAL, 0 WARNING)
- ✅ 1023/1023 tests en verde (ejecución real)
- ✅ 44/44 tareas completas
- ✅ 3 main specs creadas/actualizadas con los deltas
- ✅ Delta `roles-permisos` de `dashboard-reportes-v1` fusionada (28 permisos)
- ✅ Nota obsoleta de `dashboard-reportes-spec.md` corregida
- ✅ Change movido de `openspec/changes/` a `openspec/archive/usuarios-roles-v1/`
- ✅ `openspec/changes/` ya no contiene `usuarios-roles-v1`
- ✅ Deuda técnica y mecanismos aditivos documentados

---

## 7. Estado Final y Continuidad

| Aspecto | Estado |
|--------|--------|
| Cobertura de Requisitos | 14/14 REQs nuevos + 3 modificados incorporados |
| Test Results | 1023/1023 PASS (suite completa) |
| CRITICAL Issues | 0 |
| WARNING Issues | 0 |
| Documentación | Completa, archivada |
| Deuda Técnica | Lints `info` preexistentes y deuda de analyze ajena al change |

**Veredicto**: ✅ READY FOR PRODUCTION

### Next Steps

- Cerrar los 4 gaps PARTIAL de cobertura UI heredados de `dashboard-reportes-v1` si se quiere elevar ese change a PASS pleno.
- Limpiar los lints y warnings preexistentes de `flutter analyze` como deuda técnica separada.
- Evaluar "recordarme" y upgrade a bcrypt/Argon2 cuando exista backend (fuera de alcance de v1).

---

**Fecha de Cierre**: 2026-11-17
**Verificador**: SDD Archive Agent
**Artifact Store**: hybrid
**Status**: ✅ ARCHIVED
