\# Design: historia-clinica-v2 

## Context &amp; Scope Evolución del módulo de historia clínica (\`lib/features/consultas/\`) para soportar atenciones tipadas, exportación a PDF, escalabilidad del timeline (&gt;100 registros) y refactorización de deuda técnica. 

## Architectural Changes 

### 1\. Modelo de Datos &amp; Entidades (\`lib/features/consultas/domain/\`) 
- \*\*\`Consulta\` (Entity):\*\* 
- Agregar campo enum \`tipoEvento\`: \`consultaGeneral\`, \`vacunacion\`, \`cirugia\`, \`desparasitacion\` (por defecto \`consultaGeneral\`). 
- Agregar campos opcionales según evento: \`loteVacuna\`, \`fechaVencimientoVacuna\`, \`protocoloAnestesia\`, \`productoDesparasitante\`. 
- \*\*Adaptadores de BD / Firebase / DTOs:\*\* 
- Actualizar serialización/deserialización garantizando retrocompatibilidad con registros antiguos. 

### 2\. Exportación a PDF (\`lib/features/consultas/presentation/services/\`) 
- Incorporar paquetes \`pdf\` y \`printing\` en \`pubspec.yaml\`. 
- Crear \`HistoriaClinicaPdfService\` para armar el documento PDF consolidado con cabecera de clínica, datos de la mascota/propietario e historial cronológico de atenciones. 

### 3\. Timeline Escalable &amp; Filtros (\`lib/features/consultas/presentation/bloc/\`) 
- \*\*Paginación:\*\* Configurar consulta por lotes de 20 registros con \`ScrollController\` (infinite scroll o botón "Cargar más"). 
- \*\*Filtros UI:\*\* Estado de BLoC actualizado con \`filtroTipoEvento\`, \`filtroVeterinario\`, \`rangoFechas\` y \`queryBusqueda\`. 

### 4\. Deuda Técnica 
- Centralizar la lógica de \*soft-lock\* (deshabilitación de campos si estado es \`finalizada\`) en una extensión/helper único (\`ConsultaStatusX\`). 
- Refactorizar \`PdfValidationService\` para eliminar código duplicado de validación de archivos.