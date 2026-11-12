# Tasks: Gestión de Turnos v2 — Recordatorios y Alertas Sanitarias

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | 900–1200 |
| 400-line budget risk | High |
| Chained PRs recommended | Yes |
| Suggested split | PR 1 → PR 2 → PR 3 → PR 4 → PR 5 |
| Delivery strategy | ask-on-risk |
| Chain strategy | pending |

Decision needed before apply: Yes
Chained PRs recommended: Yes
Chain strategy: pending
400-line budget risk: High

## Regla AR de teléfonos — refina REQ-005

> Refina `04-design.md` ("Sin inferencia"). Solo AR; no-AR E.164 válidos intactos.

- Salida `549` + 10 dígitos (`^549\d{10}$`): quitar no-dígitos → `00` → `54` → `9` → `0` troncal → `15` móvil (si deja 10 dígitos) → anteponer `549`.
- Casos: `+54 9 11 1234-5678` y `011 15 1234-5678` → `5491112345678`; `0221 15 123-4567` → `5492211234567`; vacío/`abc`/longitud ≠ 10 → inválido.
- Inválido: deshabilitar envío con motivo visible; nunca construir `wa.me` parcial.

## Phase 1: Dominio (PR 1)

- [x] 1.1 Crear entidades `alerta`, `tipo_alerta`, `configuracion_recordatorios` y `i_recordatorios_repository`.
- [x] 1.2 Crear `calcular_alertas_usecase.dart` (ventanas, exclusiones, máxima vacuna/desparasitación, clave anti-duplicado).
- [x] 1.3 Crear `normalizar_telefono_usecase.dart` con regla AR y `validarTelefono()`.
- [x] 1.4 Crear use cases `construir_mensaje`, `marcar_alerta_gestionada`, `abrir_whatsapp`.
- [x] 1.5 Tests unitarios (REQ-001/002/005/006/008/009/010, incluida tabla AR).

## Phase 2: Persistencia y providers (PR 2)

- [x] 2.1 Abrir `Box<Map>('recordatorios')` en `isar_database.dart`.
- [x] 2.2 Crear `recordatorio_envio_collection.dart` y `recordatorios_dao.dart` (`getConfig`, `getEnviados`, `upsert`).
- [x] 2.3 Crear `recordatorios_repository_impl.dart` (defaults 48 h / 30 días; inválido conserva anterior).
- [x] 2.4 Crear `recordatorios_provider.dart` (`alertasProvider`, `badgeCountProvider`, `configuracionProvider`, `invalidateRecordatorios`).
- [x] 2.5 Tests de DAO y provider con caja Hive temporal.

## Phase 3: Desparasitación (PR 3)

- [x] 3.1 Agregar `fechaVencimientoDesparasitacion` nullable + `copyWith` con clear flag en `consulta.dart`. (Adelantado en PR 1: dependencia de compilación de `CalcularAlertasUseCase`.)
- [x] 3.2 Agregar `@HiveField(20)` y serialización tolerante a legacy en `consulta_collection.dart`.
- [x] 3.3 Incluir el campo en la reconstrucción de `softDelete` en `consultas_dao.dart`.
- [x] 3.4 Actualizar `consulta_form_notifier.dart` (set/clear por tipo) y bloquear si `finalizada`.
- [x] 3.5 Date picker y validación `> fechaConsulta` en `consulta_form_page.dart` (solo `desparasitacion`).
- [x] 3.6 Tests: alta, validación, tipo distinto y `fromMap` legacy (REQ-011).

## Phase 4: Bandeja (PR 4)

- [ ] 4.1 Crear `alerta_card.dart` (tipo, mascota, propietario, fecha, motivo, vencida).
- [ ] 4.2 Crear `recordatorios_page.dart`: orden, filtros, estado vacío, acción WhatsApp.
- [ ] 4.3 Crear `configuracion_recordatorios_page.dart` con rangos validados (REQ-002).
- [ ] 4.4 Rutas `/recordatorios` y `/recordatorios/configuracion` + `Badge` en `app_router.dart`.
- [ ] 4.5 Tests de widget: filtros, badge, vacío, teléfono inválido, fallo de apertura.

## Phase 5: Integración (PR 5)

- [ ] 5.1 Agregar "Recordar por WhatsApp" en `turno_detail_page.dart` (REQ-007).
- [ ] 5.2 Invalidar `alertasProvider` tras mutaciones de turnos/consultas/config (REQ-012).
- [ ] 5.3 Integrar `url_launcher`; marcar gestionada solo si `launchUrl(...externalApplication) == true`.
- [ ] 5.4 Tests de integración: consulta alimenta alerta; gestionar baja badge.
- [ ] 5.5 Ejecutar `flutter test` y `flutter analyze`; documentar la regla AR en el README.
