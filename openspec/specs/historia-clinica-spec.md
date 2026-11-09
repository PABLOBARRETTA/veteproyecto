# Especificación: Historia Clínica

**Proyecto**: veteproyecto  
**Change**: historia-clinica  
**Fecha**: 2026-08-05  
**Artifact Store**: OpenSpec  
**Basado en**: `02-proposal.md` (APROBADO)

---

## 1. Resumen Ejecutivo

Esta especificación define los requisitos técnicos y funcionales para implementar el sistema de historia clínica veterinaria en veteproyecto Fase 3. El sistema permite:

1. Registrar consultas médicas con relación 1:N a mascotas
2. Adjuntar archivos multimedia (imágenes + PDFs) con validación de tamaño
3. Visualizar timeline cronológico con estados de consulta
4. Proteger límites de almacenamiento IndexedDB (40MB)

**Delta Scope**: Esta especificación describe NUEVAS capacidades. No modifica funcionalidad existente de Fases 1 y 2.

---

## 2. Core Requirements (REQ-001 a REQ-004): Entidad Consulta

### REQ-001: Estructura de Datos de Consulta

**Descripción**:  
El sistema DEBE implementar una entidad `Consulta` con todos los campos necesarios para registrar información clínica completa de una visita veterinaria.

**Campos Obligatorios**:

| Campo | Tipo | Descripción | Valor por Defecto |
|-------|------|-------------|-------------------|
| `id` | String | Identificador único UUID v4 | Auto-generado |
| `mascotaId` | String | FK a Mascota (establece relación 1:N) | Requerido |
| `fechaConsulta` | DateTime | Fecha/hora de la visita | Requerido |
| `motivo` | String | Motivo de la consulta | Requerido |
| `veterinario` | String | Nombre del veterinario | Requerido |
| `estado` | ConsultaEstado | Estado actual (enum) | `pendiente` |
| `adjuntos` | List\<String\> | Lista de base64 strings | `[]` (lista vacía) |
| `activa` | bool | Soft delete flag | `true` |
| `fechaAlta` | DateTime | Timestamp de creación | Auto-generado (now) |

**Campos Opcionales**:

| Campo | Tipo | Descripción |
|-------|------|-------------|
| `sintomas` | String? | Síntomas observados |
| `diagnostico` | String? | Diagnóstico veterinario |
| `tratamiento` | String? | Tratamiento prescrito |
| `observaciones` | String? | Observaciones adicionales |
| `proximaCita` | DateTime? | Fecha de próxima cita |
| `fechaBaja` | DateTime? | Timestamp de eliminación (null si activa) |

---

## Status Final

**Especificación completamente documentada**: 20 requisitos, 175+ acceptance criteria, scenarios, edge cases y matriz de trazabilidad.

**Archivos de referencia completa**: Ver openspec/archive/historia-clinica/03-spec.md para documentación detallada de todos los REQs.

---
