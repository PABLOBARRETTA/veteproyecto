# Política de respaldos (Backups) — Base de datos Supabase

## 1. Alcance

Esta política aplica a la base de datos PostgreSQL administrada en Supabase del proyecto **veteproyecto** (veterinaria). Cubre:

- Backups automáticos provistos por Supabase.
- Retención y almacenamiento.
- Exportación manual con `pg_dump`.
- Procedimiento de restauración paso a paso.

> **Nota:** Los respaldos deben proteger datos clínicos, clientes, mascotas, turnos, facturación y configuración operativa. No se consideran respaldos válidos las copias locales no verificadas ni los dumps guardados solo en el equipo del desarrollador.

---

## 2. Información necesaria (obtener desde Supabase)

Desde **Supabase Dashboard → Project Settings → Database**:

- **Project ref**: identificador del proyecto (ej. `abcdxyz123`).
- **Database password**: contraseña del rol `postgres`.
- **Host**: `db.<PROJECT_REF>.supabase.co`
- **Puerto**: `5432`
- **Database**: `postgres`
- **Usuario**: `postgres`

Cadena de conexión (referencia):

```bash
postgresql://postgres:<DB_PASSWORD>@db.<PROJECT_REF>.supabase.co:5432/postgres
```

**Seguridad:**
- Nunca commitear la contraseña ni la connection string en el repo.
- Usar variables de entorno o un gestor de secretos al ejecutar comandos.
- Rotar la contraseña si se expone accidentalmente.

---

## 3. Backups automáticos (Supabase)

### 3.1. Qué provee Supabase

Supabase realiza backups automáticos de la base de datos según el plan del proyecto:

- **Plan Free/Pro (backups diarios):** snapshots automáticos diarios (según capacidad del plan).
- **Point-in-Time Recovery (PITR), si está habilitado (planes elegibles):** permite restaurar a un punto específico en el tiempo dentro de la ventana de retención configurada.

Verificar el estado real en: **Dashboard → Database → Backups**.

### 3.2. Política operativa

- Los backups automáticos de Supabase son la **primera línea de recuperación**.
- Antes de cambios críticos (migraciones grandes, limpieza de datos, cambios de esquema), confirmar que existe un backup reciente disponible.
- Para operaciones de alto riesgo, generar además un **backup manual** previo (ver sección 4).
- Revisar mensualmente que los backups automáticos se estén generando correctamente (salud/fecha del último backup).

### 3.3. Responsables

- **Responsable técnico:** verifica configuración y ejecuta restauraciones.
- **Responsable funcional (veterinaria/operación):** valida que los datos restaurados sean correctos (turnos, pacientes, historial).

---

## 4. Retención

### 4.1. Retención mínima recomendada

| Tipo | Frecuencia | Retención mínima | Ubicación |
|---|---|---:|---|
| Automático Supabase | Diario (según plan) | La provista por el plan/PITR | Supabase (gestionado) |
| Manual operativo | Antes de cada release/migración crítica | 30 días | Almacenamiento seguro del equipo |
| Manual semanal | 1 vez por semana | 8 semanas | Almacenamiento seguro del equipo |
| Manual mensual | 1 vez por mes | 12 meses | Almacenamiento seguro (copia offline/fría) |

> Ajustar la retención si existen requisitos legales/contables locales. Ante duda, conservar más tiempo.

### 4.2. Reglas de almacenamiento

- Guardar los dumps en un almacenamiento con acceso restringido (ej. bucket privado, carpeta cifrada corporativa).
- Mantener al menos **2 copias**: una en la nube (segura) y una offline/fría para los backups mensuales.
- Nombrar archivos con fecha y tipo:
  - `veteproyecto_prod_YYYYMMDD_HHMM_full.dump`
  - `veteproyecto_prod_YYYYMMDD_HHMM_schema.sql`
- Registrar cada backup manual en una bitácora (fecha, responsable, tipo, ubicación, hash/tamaño).

### 4.3. Verificación

- **Mensual:** restaurar un backup manual en un entorno de prueba y validar consultas básicas.
- **Por cada backup manual crítico:** comprobar que el archivo no esté vacío y que `pg_restore --list`/`psql` pueda leerlo.

---

## 5. Exportación manual con `pg_dump`

### 5.1. Prerrequisitos

- Tener instalado PostgreSQL client tools (`pg_dump`, `pg_restore`, `psql`).
  - Windows: instalar PostgreSQL o usar los binarios de client tools; verificar con `pg_dump --version`.
- Acceso de red al host de Supabase.
- Credenciales de base de datos (ver sección 2).

> Recomendado: usar una versión de `pg_dump` igual o mayor a la versión del servidor PostgreSQL de Supabase.

### 5.2. Variables de entorno (PowerShell)

```powershell
$env:SUPABASE_DB_HOST = "db.<PROJECT_REF>.supabase.co"
$env:SUPABASE_DB_PORT = "5432"
$env:SUPABASE_DB_NAME = "postgres"
$env:SUPABASE_DB_USER = "postgres"
$env:SUPABASE_DB_PASSWORD = "<DB_PASSWORD>"
```

### 5.3. Backup completo (recomendado, formato custom)

Genera un archivo comprimido y flexible para restaurar con `pg_restore`:

```powershell
$fecha = Get-Date -Format "yyyyMMdd_HHmm"
pg_dump `
  --host=$env:SUPABASE_DB_HOST `
  --port=$env:SUPABASE_DB_PORT `
  --username=$env:SUPABASE_DB_USER `
  --dbname=$env:SUPABASE_DB_NAME `
  --format=custom `
  --no-owner `
  --no-privileges `
  --file="veteproyecto_prod_${fecha}_full.dump"
```

Cuando pida contraseña, ingresar `$env:SUPABASE_DB_PASSWORD` (o configurar `PGPASSWORD` temporalmente en la sesión).

Alternativa con `PGPASSWORD` en la misma sesión PowerShell:

```powershell
$env:PGPASSWORD = $env:SUPABASE_DB_PASSWORD
$fecha = Get-Date -Format "yyyyMMdd_HHmm"
pg_dump --host=$env:SUPABASE_DB_HOST --port=$env:SUPABASE_DB_PORT --username=$env:SUPABASE_DB_USER --dbname=$env:SUPABASE_DB_NAME --format=custom --no-owner --no-privileges --file="veteproyecto_prod_${fecha}_full.dump"
Remove-Item Env:PGPASSWORD
```

### 5.4. Backup completo en SQL plano (alternativa)

Útil para inspección manual o restauración con `psql`:

```powershell
$env:PGPASSWORD = $env:SUPABASE_DB_PASSWORD
$fecha = Get-Date -Format "yyyyMMdd_HHmm"
pg_dump --host=$env:SUPABASE_DB_HOST --port=$env:SUPABASE_DB_PORT --username=$env:SUPABASE_DB_USER --dbname=$env:SUPABASE_DB_NAME --format=plain --no-owner --no-privileges --file="veteproyecto_prod_${fecha}_full.sql"
Remove-Item Env:PGPASSWORD
```

### 5.5. Backups parciales (opcionales)

Solo esquema:

```powershell
$env:PGPASSWORD = $env:SUPABASE_DB_PASSWORD
$fecha = Get-Date -Format "yyyyMMdd_HHmm"
pg_dump --host=$env:SUPABASE_DB_HOST --port=$env:SUPABASE_DB_PORT --username=$env:SUPABASE_DB_USER --dbname=$env:SUPABASE_DB_NAME --schema-only --no-owner --no-privileges --file="veteproyecto_prod_${fecha}_schema.sql"
Remove-Item Env:PGPASSWORD
```

Solo datos:

```powershell
$env:PGPASSWORD = $env:SUPABASE_DB_PASSWORD
$fecha = Get-Date -Format "yyyyMMdd_HHmm"
pg_dump --host=$env:SUPABASE_DB_HOST --port=$env:SUPABASE_DB_PORT --username=$env:SUPABASE_DB_USER --dbname=$env:SUPABASE_DB_NAME --data-only --no-owner --no-privileges --file="veteproyecto_prod_${fecha}_data.sql"
Remove-Item Env:PGPASSWORD
```

### 5.6. Verificación del dump

Para formato custom (`.dump`):

```powershell
pg_restore --list .\veteproyecto_prod_YYYYMMDD_HHMM_full.dump | Select-Object -First 20
```

Comprobaciones mínimas:
- El archivo existe y tiene tamaño > 0.
- `pg_restore --list` muestra objetos (tablas, funciones, etc.).
- El backup se copió al almacenamiento seguro definido.

---

## 6. Procedimiento de restauración paso a paso

### 6.1. Principios

- **No restaurar a ciegas en producción.** Primero validar en un entorno de prueba.
- Definir el **punto objetivo de restauración** (último backup diario, o momento previo al incidente).
- Comunicar una ventana de mantenimiento: la restauración puede sobrescribir datos recientes.
- Si el incidente es por migración fallida, preferir restaurar el backup tomado inmediatamente antes de la migración.

### 6.2. Opción A — Restaurar desde backup automático de Supabase (recomendada)

Usar cuando se necesita volver al estado gestionado por Supabase (backup diario o PITR).

1. **Declarar incidente y congelar cambios**
   - Pausar despliegues y operaciones que escriban en la DB (app en mantenimiento).
   - Registrar hora del incidente y último dato válido conocido.
2. **Identificar el backup/punto de restauración**
   - Ir a **Supabase Dashboard → Database → Backups**.
   - Seleccionar el backup diario o el timestamp PITR (si está disponible).
3. **Ejecutar restauración en Supabase**
   - Iniciar la restauración desde el dashboard siguiendo el flujo de Supabase.
   - Confirmar el proyecto y el punto seleccionado (doble verificación).
4. **Esperar finalización**
   - Monitorear el estado en el dashboard hasta que termine.
5. **Validación técnica**
   - Verificar conexión de la app.
   - Revisar tablas críticas (clientes, mascotas, turnos, historial clínico, usuarios/roles).
   - Ejecutar smoke tests de la app.
6. **Validación funcional**
   - El responsable funcional confirma que los datos clave están correctos.
7. **Reabrir servicio y documentar**
   - Salir de mantenimiento.
   - Registrar en bitácora: causa, backup usado, hora inicio/fin, datos perdidos (si hubo), acciones preventivas.

### 6.3. Opción B — Restaurar desde dump manual (`.dump` / `pg_dump custom`)

Usar para restaurar en una base de prueba, una base nueva, o un entorno controlado.

#### Paso 1: Preparar entorno

- Confirmar el archivo de backup a usar y su integridad (`pg_restore --list`).
- Definir base destino (NO usar producción sin aprobación explícita).

#### Paso 2: Crear base de destino (entorno de prueba)

Ejemplo local o en instancia de prueba:

```powershell
$env:PGPASSWORD = "<PASSWORD_DESTINO>"
createdb --host=<HOST_DESTINO> --port=5432 --username=<USUARIO_DESTINO> veteproyecto_restore_test
```

#### Paso 3: Restaurar con `pg_restore`

```powershell
$env:PGPASSWORD = "<PASSWORD_DESTINO>"
pg_restore `
  --host=<HOST_DESTINO> `
  --port=5432 `
  --username=<USUARIO_DESTINO> `
  --dbname=veteproyecto_restore_test `
  --no-owner `
  --no-privileges `
  --clean `
  --if-exists `
  --verbose `
  .\veteproyecto_prod_YYYYMMDD_HHMM_full.dump
Remove-Item Env:PGPASSWORD
```

Notas:
- `--clean --if-exists` ayuda al restaurar sobre una base existente.
- Algunos warnings de objetos de extensión/roles propios de Supabase pueden aparecer; revisar que las tablas y datos de la app se hayan restaurado.

#### Paso 4: Validar

- Contar registros en tablas críticas y comparar con lo esperado.
- Abrir la app apuntando al entorno restaurado y hacer smoke tests.
- Validar permisos/RLS si la restauración se hizo fuera de Supabase.

#### Paso 5: Promover a producción (solo si aplica)

- La restauración directa sobre la base productiva de Supabase puede requerir coordinación y puede no ser el camino recomendado para todos los objetos gestionados por la plataforma.
- Preferir **Opción A** para producción gestionada por Supabase.
- Si se requiere carga manual a producción, hacerlo solo con ventana de mantenimiento, backup previo y plan de rollback.

### 6.4. Opción C — Restaurar desde SQL plano (`.sql`)

```powershell
$env:PGPASSWORD = "<PASSWORD_DESTINO>"
psql --host=<HOST_DESTINO> --port=5432 --username=<USUARIO_DESTINO> --dbname=<DB_DESTINO> --file=".\veteproyecto_prod_YYYYMMDD_HHMM_full.sql"
Remove-Item Env:PGPASSWORD
```

Usar preferentemente en entornos de prueba o bases vacías.

---

## 7. Procedimiento ante incidentes (resumen rápido)

1. Detectar incidente y **congelar escrituras** (modo mantenimiento).
2. Definir alcance: ¿tabla afectada, migración fallida, corrupción, borrado masivo?
3. Elegir punto de recuperación (RPO): último dato válido.
4. Tomar backup del estado actual (aunque esté dañado) para auditoría.
5. Restaurar (Opción A en Supabase preferida).
6. Validar técnica + funcional.
7. Reabrir servicio.
8. Documentar postmortem y acción preventiva.

---

## 8. Checklist de cumplimiento

- [ ] Backups automáticos activos en Supabase.
- [ ] Backup manual antes de migraciones críticas.
- [ ] Backup semanal y mensual almacenado en ubicación segura.
- [ ] Prueba de restauración mensual realizada.
- [ ] Credenciales fuera del repositorio.
- [ ] Bitácora de backups/restauraciones actualizada.

---

## 9. Referencias operativas del proyecto

- Migración inicial del esquema: `supabase/migrations/20261206000000_esquema_inicial_completo.sql`
- Documentación Supabase (backups): https://supabase.com/docs/guides/platform/backups
- Documentación PostgreSQL (`pg_dump`): https://www.postgresql.org/docs/current/app-pgdump.html
- Documentación PostgreSQL (`pg_restore`): https://www.postgresql.org/docs/current/app-pgrestore.html
