# Especificación: Completar Campos Mascotas y Propietarios

**Fecha**: 2026-08-04  
**Proyecto**: veteproyecto  
**Estado**: Especificación Funcional  
**Basado en**: Proposal v1 (02-proposal.md)

---

## 1. Resumen Ejecutivo

**Objetivo**: Completar campos faltantes de Mascotas (fecha nacimiento, foto) y Propietarios (DNI, dirección) con UI completa y base de datos backward-compatible.

**Alcance Funcional**:
- Captura de fecha de nacimiento en formulario de mascotas
- Captura y compresión de foto de mascota (base64)
- Captura de DNI con validación (formato argentino)
- Captura de dirección multiline
- Visualización de todos los campos en detail pages
- Creación de PropietarioDetailPage con mascotas asociadas

**Usuarios Afectados**:
- Veterinarios (registran datos completos de pacientes)
- Recepcionistas (gestionan propietarios con información de contacto)

---

## 2. Requisitos Funcionales

### REQ-001: Captura de Fecha de Nacimiento (Mascota)

**Descripción**: El formulario de creación de mascotas debe permitir ingresar la fecha de nacimiento mediante un DatePicker nativo.

**Prioridad**: Media  
**Estado**: Nuevo  

**Criterios de Aceptación**:

**AC-001.1**: Campo visible en formulario
- DADO que estoy en mascota_form_page
- CUANDO visualizo el formulario
- ENTONCES debo ver un campo "Fecha de Nacimiento"
- Y debe tener un ícono de calendario
- Y debe mostrar placeholder "Seleccionar fecha" si está vacío

**AC-001.2**: Selección de fecha válida
- DADO que estoy en el formulario de mascota
- CUANDO toco el campo "Fecha de Nacimiento"
- ENTONCES se abre un DatePicker nativo de Flutter
- Y el DatePicker debe tener locale español ('es')
- Y la fecha inicial debe ser hoy
- CUANDO selecciono una fecha pasada válida (ej: 2020-01-01)
- ENTONCES la fecha se muestra formateada como "DD/MM/AAAA" (ej: "01/01/2020")
- Y el formulario actualiza el valor de fechaNacimiento

**AC-001.3**: Restricción de fechas futuras
- DADO que abrí el DatePicker
- CUANDO intento seleccionar una fecha futura
- ENTONCES el DatePicker debe tener `lastDate: DateTime.now()`
- Y no permite seleccionar fechas futuras

**AC-001.4**: Restricción de fechas muy antiguas
- DADO que abrí el DatePicker
- ENTONCES el DatePicker debe tener `firstDate: DateTime(1900)`
- Y no permite fechas anteriores a 1900

**AC-001.5**: Cancelación del DatePicker
- DADO que abrí el DatePicker
- CUANDO presiono "Cancelar" o fuera del diálogo
- ENTONCES el campo queda con su valor anterior
- Y no se actualiza fechaNacimiento

**AC-001.6**: Campo opcional
- DADO que estoy creando una mascota
- CUANDO dejo el campo "Fecha de Nacimiento" vacío
- Y completo los demás campos requeridos
- ENTONCES el formulario permite guardar
- Y el campo fechaNacimiento se guarda como `null` en Hive

**AC-001.7**: Persistencia
- DADO que guardé una mascota con fecha de nacimiento
- CUANDO recargo la aplicación
- Y navego al detalle de la mascota
- ENTONCES la fecha de nacimiento debe aparecer en el formato "DD/MM/AAAA"

**Validaciones**:
- ❌ Sin validaciones estrictas (campo opcional)
- ✅ Restricción: fecha >= 1900-01-01
- ✅ Restricción: fecha <= DateTime.now()

**UI/UX**:
- Label: "Fecha de Nacimiento"
- Placeholder: "Seleccionar fecha" (texto gris)
- Icono: `Icons.calendar_today` (Kanagawa accent color #7FB4CA)
- Formato display: DD/MM/AAAA (español)
- DatePicker locale: `Locale('es')`

**Datos Técnicos**:
- Campo entity: `fechaNacimiento: DateTime?`
- Persistencia Hive: ISO 8601 string (`toIso8601String()`)
- Deserialización: `DateTime.parse(map['fechaNacimiento'])`

---

### REQ-002: Captura de Foto (Mascota) con VeteImagePicker

**Descripción**: El formulario de creación de mascotas debe permitir agregar una foto de la mascota mediante un widget custom que comprime y codifica en base64.

**Prioridad**: Alta (NFR-002 web compatibility)  
**Estado**: Nuevo  

**Criterios de Aceptación**:

**AC-002.1**: Widget visible en formulario
- DADO que estoy en mascota_form_page
- CUANDO visualizo el formulario
- ENTONCES debo ver un widget VeteImagePicker
- Y debe mostrar botón "Agregar foto" con ícono de imagen
- Y el botón debe usar VeteColors.accent (#7FB4CA)

**AC-002.2**: Selección de foto válida (< 2MB)
- DADO que el formulario no tiene foto
- CUANDO presiono "Agregar foto"
- ENTONCES se abre el file picker nativo
- CUANDO selecciono una imagen de 1.5MB (1920x1080)
- ENTONCES el widget muestra un loading indicator
- Y la imagen se comprime automáticamente (resize 800x800px, quality 85%)
- Y se codifica en base64
- Y se muestra un preview thumbnail (150x150px) de la imagen comprimida
- Y aparece un botón X para remover la foto
- Y el tamaño estimado del base64 es ~200KB

**AC-002.3**: Validación de tamaño (> 2MB)
- DADO que el formulario no tiene foto
- CUANDO selecciono una imagen de 3MB
- ENTONCES se muestra un SnackBar con mensaje:
  - "La imagen debe ser menor a 2MB"
  - Color de fondo: VeteColors.error (#C34043)
- Y la foto NO se agrega
- Y el widget sigue mostrando "Agregar foto"

**AC-002.4**: Preview de foto
- DADO que agregué una foto válida
- CUANDO veo el widget
- ENTONCES debo ver:
  - Preview de la imagen (Image.memory con base64 decoded)
  - Tamaño del preview: 150x150px
  - Border-radius: VeteRadii.md (12px)
  - Botón X en esquina superior derecha
  - Botón X con fondo VeteColors.surface (#1F1F28)
  - Icono X con color VeteColors.error (#C34043)

**AC-002.5**: Remover foto
- DADO que el widget tiene una foto
- CUANDO presiono el botón X
- ENTONCES el preview desaparece
- Y vuelve a mostrarse "Agregar foto"
- Y el callback `onImageSelected` recibe `null`
- Y el formulario borra el valor de foto

**AC-002.6**: Compresión automática
- DADO que seleccioné una imagen de 2000x3000px
- CUANDO la imagen se procesa
- ENTONCES:
  - Se redimensiona a 800x1200px (mantiene aspect ratio)
  - Se aplica quality 85% JPEG
  - Se codifica en base64
  - Tamaño final estimado: ~150-300KB (dependiendo de contenido)

**AC-002.7**: Cambiar foto existente
- DADO que ya agregué una foto
- CUANDO presiono sobre el preview
- ENTONCES se abre nuevamente el file picker
- CUANDO selecciono una nueva imagen
- ENTONCES la foto anterior se reemplaza
- Y se muestra el preview de la nueva foto comprimida

**AC-002.8**: Campo opcional
- DADO que estoy creando una mascota
- CUANDO dejo el VeteImagePicker sin foto
- ENTONCES el formulario permite guardar
- Y el campo foto se guarda como `null` en Hive

**AC-002.9**: Persistencia
- DADO que guardé una mascota con foto
- CUANDO recargo la aplicación
- Y navego al detalle de la mascota
- ENTONCES la foto debe mostrarse correctamente
- Y debe ser la misma imagen (base64 persiste en IndexedDB/Hive)

**AC-002.10**: Error de formato inválido
- DADO que seleccioné un archivo que no es imagen (ej: PDF)
- CUANDO el widget intenta decodificar
- ENTONCES se muestra SnackBar "Formato no soportado"
- Y la foto NO se agrega

**Validaciones**:
- ✅ Tamaño original < 2MB (antes de compresión)
- ✅ Formato: imagen decodificable por package `image` (PNG, JPEG, etc.)
- ❌ Sin validación de dimensiones mínimas (acepta cualquier tamaño)

**UI/UX**:
- Botón "Agregar foto": OutlinedButton.icon
  - Icono: `Icons.add_photo_alternate`
  - Color: VeteColors.accent (#7FB4CA)
  - Border: 1px solid accent
  - Padding: horizontal VeteSpacing.lg, vertical VeteSpacing.md
- Preview:
  - ClipRRect con borderRadius VeteRadii.md
  - Tamaño: 150x150px
  - Fit: BoxFit.cover
  - Botón X: IconButton con Icons.close
- Loading: CircularProgressIndicator (VeteColors.accent)
- SnackBar error: fondo VeteColors.error, texto blanco

**Datos Técnicos**:
- Campo entity: `foto: String?` (base64 encoded)
- Persistencia Hive: string directo (sin transformación)
- Display: `Image.memory(base64Decode(foto!))`
- Compression: package `image` (resize + encodeJpg)
- File picker: package `image_picker`

**Dependencies**:
```yaml
dependencies:
  image_picker: ^1.0.0
  image: ^4.1.0
```

---

### REQ-003: Captura de DNI (Propietario)

**Descripción**: El formulario de creación de propietarios debe permitir ingresar el DNI con validación de formato argentino (7-8 dígitos).

**Prioridad**: Media  
**Estado**: Nuevo  

**Criterios de Aceptación**:

**AC-003.1**: Campo visible en formulario
- DADO que estoy en propietario_form_page
- CUANDO visualizo el formulario
- ENTONCES debo ver un campo "DNI"
- Y debe tener un ícono de identificación
- Y debe mostrar hint "Opcional" en gris

**AC-003.2**: Ingreso de DNI válido (7 dígitos)
- DADO que estoy en el formulario de propietario
- CUANDO ingreso "1234567" (7 dígitos)
- ENTONCES el campo acepta el valor
- Y no muestra error
- CUANDO guardo el formulario
- ENTONCES el DNI se persiste correctamente en Hive

**AC-003.3**: Ingreso de DNI válido (8 dígitos)
- DADO que estoy en el formulario de propietario
- CUANDO ingreso "12345678" (8 dígitos)
- ENTONCES el campo acepta el valor
- Y no muestra error
- CUANDO guardo el formulario
- ENTONCES el DNI se persiste correctamente

**AC-003.4**: Validación de formato inválido (letras)
- DADO que estoy ingresando DNI
- CUANDO escribo "ABC12345"
- Y toco fuera del campo (unfocus)
- ENTONCES se muestra mensaje de error:
  - "DNI debe contener solo números (7 u 8 dígitos)"
  - Color: VeteColors.error (#C34043)
- Y el formulario NO permite guardar

**AC-003.5**: Validación de formato inválido (símbolos)
- DADO que estoy ingresando DNI
- CUANDO escribo "12.345.678" o "12-345-678"
- ENTONCES se muestra error "DNI debe contener solo números (7 u 8 dígitos)"
- Y el formulario NO permite guardar

**AC-003.6**: Validación de longitud incorrecta
- DADO que estoy ingresando DNI
- CUANDO escribo "12345" (5 dígitos)
- O escribo "123456789" (9 dígitos)
- ENTONCES se muestra error "DNI debe tener 7 u 8 dígitos"
- Y el formulario NO permite guardar

**AC-003.7**: Campo opcional (puede dejarse vacío)
- DADO que estoy creando un propietario
- CUANDO dejo el campo DNI vacío
- Y completo los demás campos requeridos (nombre, apellido, teléfono)
- ENTONCES el formulario permite guardar
- Y el campo dni se guarda como `null` en Hive
- Y no se muestra error de validación

**AC-003.8**: Persistencia
- DADO que guardé un propietario con DNI "12345678"
- CUANDO recargo la aplicación
- Y navego al detalle del propietario
- ENTONCES el DNI debe mostrarse como "12345678" (sin formato)

**Validaciones**:
- ✅ Regex: `^\d{7,8}$` (solo 7 u 8 dígitos numéricos)
- ✅ Opcional: campo puede ser null (si está vacío)
- ❌ Sin validación AFIP/RENAPER (fuera de scope MVP)

**UI/UX**:
- Label: "DNI"
- Hint: "Opcional" (texto gris claro)
- Icono: `Icons.badge` (VeteColors.textSecondary #727169)
- Keyboard: `TextInputType.number` (teclado numérico)
- MaxLength: 8 caracteres
- Error display: debajo del campo, VeteColors.error

**Datos Técnicos**:
- Campo entity: `dni: String?`
- Persistencia Hive: string directo (sin transformación)
- Validación: `Validators.pattern(r'^\d{7,8}$')` (reactive_forms o manual)

**Mensaje de Error**:
- Si contiene no-dígitos: "DNI debe contener solo números (7 u 8 dígitos)"
- Si longitud incorrecta: "DNI debe tener 7 u 8 dígitos"

---

### REQ-004: Captura de Dirección (Propietario)

**Descripción**: El formulario de creación de propietarios debe permitir ingresar la dirección completa en un campo de texto multiline.

**Prioridad**: Baja  
**Estado**: Nuevo  

**Criterios de Aceptación**:

**AC-004.1**: Campo visible en formulario
- DADO que estoy en propietario_form_page
- CUANDO visualizo el formulario
- ENTONCES debo ver un campo "Dirección"
- Y debe permitir múltiples líneas (min 3 líneas visibles)
- Y debe mostrar hint "Opcional"

**AC-004.2**: Ingreso de dirección válida
- DADO que estoy en el formulario de propietario
- CUANDO ingreso:
  ```
  Av. Siempre Viva 742
  Piso 3, Depto B
  Springfield, Buenos Aires
  ```
- ENTONCES el campo acepta el texto multiline
- Y los saltos de línea se preservan
- CUANDO guardo el formulario
- ENTONCES la dirección se persiste con saltos de línea en Hive

**AC-004.3**: Campo opcional
- DADO que estoy creando un propietario
- CUANDO dejo el campo "Dirección" vacío
- ENTONCES el formulario permite guardar
- Y el campo direccion se guarda como `null` en Hive

**AC-004.4**: Sin validación de formato
- DADO que estoy ingresando dirección
- CUANDO escribo texto libre (números, letras, símbolos)
- ENTONCES el campo acepta cualquier contenido
- Y no hay restricciones de formato

**AC-004.5**: Persistencia
- DADO que guardé un propietario con dirección multiline
- CUANDO recargo la aplicación
- Y navego al detalle del propietario
- ENTONCES la dirección debe mostrarse con los saltos de línea preservados

**Validaciones**:
- ❌ Sin validaciones (texto libre)
- ✅ Opcional: campo puede ser null

**UI/UX**:
- Label: "Dirección"
- Hint: "Opcional" (texto gris claro)
- Icono: `Icons.location_on` (VeteColors.textSecondary)
- MinLines: 3
- MaxLines: 5 (luego scroll)
- Keyboard: `TextInputType.multiline`

**Datos Técnicos**:
- Campo entity: `direccion: String?`
- Persistencia Hive: string directo (saltos de línea como `\n`)
- Display: Text widget preserva `\n` automáticamente

---

### REQ-005: Display de Foto en MascotaDetailHeader

**Descripción**: El header de detalle de mascota debe mostrar la foto (si existe) en lugar del TODO actual, o un placeholder si es null.

**Prioridad**: Media  
**Estado**: Completar TODO existente  

**Criterios de Aceptación**:

**AC-005.1**: Display con foto (no null)
- DADO que una mascota tiene campo `foto` con base64 válido
- CUANDO navego a mascota_detail_page
- ENTONCES en el header debo ver:
  - CircleAvatar con la imagen decodificada (`Image.memory(base64Decode(foto))`)
  - Radio: 50px
  - Border: 2px solid VeteColors.primary (#938AA9)
  - La imagen debe cubrir el avatar (BoxFit.cover)

**AC-005.2**: Display sin foto (null)
- DADO que una mascota tiene campo `foto` null (o registro viejo sin campo)
- CUANDO navego a mascota_detail_page
- ENTONCES en el header debo ver:
  - CircleAvatar con ícono placeholder
  - Icono: `Icons.pets` (VeteColors.textSecondary #727169)
  - Fondo: VeteColors.surface (#1F1F28)
  - Radio: 50px
  - Border: 2px solid VeteColors.divider (#2A2A37)

**AC-005.3**: Error de decodificación
- DADO que una mascota tiene campo `foto` con base64 corrupto
- CUANDO navego a mascota_detail_page
- ENTONCES debe mostrar el placeholder (ícono `Icons.pets`)
- Y debe loggear el error en console (no crash)

**Validaciones**:
- ✅ Manejo de null gracefully (sin crash)
- ✅ Manejo de base64 inválido (sin crash)

**UI/UX**:
- Con foto: CircleAvatar con Image.memory
  - Radio: 50px
  - Border: 2px VeteColors.primary
  - Fit: BoxFit.cover
- Sin foto: CircleAvatar con Icons.pets
  - Radio: 50px
  - Background: VeteColors.surface
  - Border: 2px VeteColors.divider
  - Icon color: VeteColors.textSecondary

**Datos Técnicos**:
- Cambio en: `lib/features/mascotas/presentation/widgets/mascota_detail_header.dart`
- Reemplazar TODO con lógica condicional:
  ```dart
  mascota.foto != null
    ? CircleAvatar(backgroundImage: MemoryImage(base64Decode(mascota.foto!)))
    : CircleAvatar(child: Icon(Icons.pets, color: colors.textSecondary))
  ```

---

### REQ-006: PropietarioDetailPage - Creación Completa

**Descripción**: Crear una página de detalle para propietarios que muestre datos personales (incluyendo DNI y dirección) y lista de mascotas asociadas, siguiendo estética Kanagawa Dragon.

**Prioridad**: Alta (cierra módulo Gestión de Clientes)  
**Estado**: Nuevo  

**Criterios de Aceptación**:

**AC-006.1**: Navegación a la página
- DADO que estoy en propietarios_page (lista)
- CUANDO toco una tarjeta de propietario
- ENTONCES navego a `/propietarios/:id` (PropietarioDetailPage)
- Y la página se carga con el ID del propietario

**AC-006.2**: Header con VeteAppBar
- DADO que estoy en PropietarioDetailPage
- CUANDO la página carga
- ENTONCES debo ver:
  - VeteAppBar con logo de veterinaria
  - Título: "Detalle de Propietario"
  - Botón back (← izquierda)
  - Fondo: VeteColors.surface (#1F1F28)

**AC-006.3**: Estado Loading
- DADO que la página está cargando datos
- CUANDO el provider está en estado AsyncLoading
- ENTONCES debo ver:
  - CircularProgressIndicator centrado
  - Color: VeteColors.accent (#7FB4CA)
  - Texto "Cargando..." debajo (VeteColors.textSecondary)

**AC-006.4**: Estado Error
- DADO que ocurrió un error al cargar el propietario
- CUANDO el provider está en estado AsyncError
- ENTONCES debo ver:
  - Ícono de error (Icons.error_outline)
  - Color: VeteColors.error (#C34043)
  - Mensaje: "Error al cargar propietario"
  - Detalles del error debajo (texto pequeño)
  - Botón "Reintentar" (VeteColors.accent)

**AC-006.5**: Estado Not Found
- DADO que el propietario con ID no existe
- CUANDO el provider retorna null
- ENTONCES debo ver:
  - Ícono de búsqueda (Icons.search_off)
  - Color: VeteColors.textSecondary
  - Mensaje: "Propietario no encontrado"
  - Botón "Volver" que navega a lista

**AC-006.6**: Sección Datos Personales (con DNI y dirección)
- DADO que el propietario cargó correctamente
- CUANDO visualizo la página
- ENTONCES debo ver una VeteCard con:
  - Título: "Datos Personales" (VeteColors.textPrimary, bold)
  - Fondo: VeteColors.surface (#1F1F28)
  - Border-radius: VeteRadii.md (12px)
  - Padding: VeteSpacing.lg
  - Rows con InfoRow component:
    - "Nombre": `${propietario.nombre} ${propietario.apellido}`
    - "DNI": `propietario.dni ?? 'Sin datos'` (placeholder si null)
    - "Teléfono": `propietario.telefono`
    - "Email": `propietario.email ?? 'Sin datos'` (placeholder si null)
    - "Dirección": `propietario.direccion ?? 'Sin datos'` (placeholder si null, multiline si existe)

**AC-006.7**: Placeholder para campos null
- DADO que un propietario tiene dni = null
- CUANDO visualizo "Datos Personales"
- ENTONCES el row de DNI debe mostrar:
  - Label: "DNI" (VeteColors.textSecondary)
  - Value: "Sin datos" (VeteColors.textSecondary, italic)
- Y lo mismo para email y dirección si son null

**AC-006.8**: Dirección multiline
- DADO que un propietario tiene dirección con saltos de línea
- CUANDO visualizo "Datos Personales"
- ENTONCES el row de "Dirección" debe:
  - Mostrar el texto completo con saltos de línea preservados
  - Usar Text widget con softWrap: true
  - MaxLines: null (sin truncar)

**AC-006.9**: Sección Mascotas Asociadas - Con mascotas
- DADO que el propietario tiene 2 mascotas asociadas
- CUANDO visualizo la página
- ENTONCES debo ver una VeteCard con:
  - Título: "Mascotas" (VeteColors.textPrimary, bold)
  - Fondo: VeteColors.surface
  - Lista de mascotas:
    - Cada mascota en un ListTile
    - Leading: CircleAvatar con ícono Icons.pets (o foto si existe)
    - Title: Nombre de la mascota (VeteColors.textPrimary)
    - Subtitle: Especie (ej: "Perro") (VeteColors.textSecondary)
    - Trailing: VeteChip con estado
      - "Activo" (ChipType.success) si estado = true
      - "Dado de baja" (ChipType.error) si estado = false
    - Tap: navega a MascotaDetailPage(mascotaId)
    - Divider entre mascotas (VeteColors.divider)

**AC-006.10**: Sección Mascotas Asociadas - Sin mascotas
- DADO que el propietario NO tiene mascotas asociadas
- CUANDO visualizo la página
- ENTONCES debo ver una VeteCard con:
  - Título: "Mascotas"
  - Contenido: Centrado
    - Ícono: Icons.pets_outlined (VeteColors.textSecondary)
    - Texto: "Sin mascotas asociadas" (VeteColors.textSecondary)
  - No mostrar lista vacía

**AC-006.11**: Navegación a detalle de mascota
- DADO que estoy en PropietarioDetailPage con mascotas
- CUANDO toco una mascota de la lista
- ENTONCES navego a MascotaDetailPage con el ID de la mascota
- Y puedo volver con botón back

**AC-006.12**: Estética Kanagawa Dragon (compliance)
- DADO que visualizo PropietarioDetailPage
- ENTONCES debo verificar:
  - ✅ VeteAppBar con logo (asset)
  - ✅ Fondo página: VeteColors.background (#181820)
  - ✅ VeteCard con VeteColors.surface (#1F1F28)
  - ✅ Textos primarios: VeteColors.textPrimary (#C5C9C5)
  - ✅ Textos secundarios: VeteColors.textSecondary (#727169)
  - ✅ Chips: VeteChip (success #76946A / error #C34043)
  - ✅ Border-radius: VeteRadii.md (12px)
  - ✅ Spacing: VeteSpacing tokens (lg = 16px, md = 12px)
  - ✅ Dividers: VeteColors.divider (#2A2A37)

**Validaciones**:
- ✅ Propietario debe existir (verificar provider)
- ✅ Manejo de mascotas lista vacía
- ✅ Manejo de campos null en propietario

**UI/UX**:
- AppBar: VeteAppBar(title: 'Detalle de Propietario')
- Body: SingleChildScrollView con padding VeteSpacing.lg
- Cards: VeteCard con spacing VeteSpacing.lg entre ellas
- Estados: AsyncValue.when (data, loading, error)

**Datos Técnicos**:
- Archivo: `lib/features/mascotas/presentation/pages/propietario_detail_page.dart`
- Riverpod: `getPropietarioByIdProvider(String id)`
- Query mascotas: `getMascotasByPropietarioIdProvider(String propietarioId)` (nuevo provider)
- Routing: GoRoute `/propietarios/:id`

**Components Reutilizados**:
- VeteAppBar (core/ui/widgets)
- VeteCard (core/ui/widgets)
- VeteChip (core/ui/widgets)
- MascotaInfoCard (puede reutilizarse para "Datos Personales")
- InfoRow (de mascota_info_card)

---

### REQ-007: Backwards Compatibility - Database Behavior

**Descripción**: La deserialización de entities desde Hive debe manejar gracefully la ausencia de nuevos campos (dni, direccion, foto) en registros creados antes de esta feature.

**Prioridad**: Crítica (NFR-001)  
**Estado**: Nuevo  

**Criterios de Aceptación**:

**AC-007.1**: Registro Mascota sin foto (fromMap)
- DADO que existe en Hive un registro de Mascota creado antes de esta feature:
  ```dart
  {
    'id': 'masc-1',
    'nombre': 'Firulais',
    'especie': 'perro',
    // SIN campo 'foto'
  }
  ```
- CUANDO se ejecuta `MascotaCollection.fromMap(map)`
- ENTONCES:
  - El campo `foto` debe ser `null` (sin crash)
  - Los demás campos se deserializan correctamente
  - La entity Mascota se construye exitosamente

**AC-007.2**: Registro Mascota sin fechaNacimiento (fromMap)
- DADO que existe en Hive un registro sin 'fechaNacimiento':
  ```dart
  {
    'id': 'masc-2',
    'nombre': 'Michi',
    // SIN campo 'fechaNacimiento'
  }
  ```
- CUANDO se ejecuta `fromMap(map)`
- ENTONCES el campo `fechaNacimiento` debe ser `null` (sin crash)

**AC-007.3**: Registro Propietario sin dni ni direccion (fromMap)
- DADO que existe en Hive un registro de Propietario creado antes de esta feature:
  ```dart
  {
    'id': 'prop-1',
    'nombre': 'Juan',
    'apellido': 'Pérez',
    'telefono': '1234567890',
    // SIN 'dni' ni 'direccion'
  }
  ```
- CUANDO se ejecuta `PropietarioCollection.fromMap(map)`
- ENTONCES:
  - El campo `dni` debe ser `null` (sin crash)
  - El campo `direccion` debe ser `null` (sin crash)
  - Los demás campos se deserializan correctamente

**AC-007.4**: Registro nuevo con todos los campos (toMap)
- DADO que creo una Mascota nueva con foto:
  ```dart
  Mascota(
    id: 'masc-3',
    nombre: 'Rex',
    foto: 'base64string...',
    fechaNacimiento: DateTime(2020, 1, 1),
  )
  ```
- CUANDO se ejecuta `toMap()`
- ENTONCES el Map debe incluir:
  ```dart
  {
    'id': 'masc-3',
    'nombre': 'Rex',
    'foto': 'base64string...',
    'fechaNacimiento': '2020-01-01T00:00:00.000',
  }
  ```
- Y todos los campos nuevos están presentes

**AC-007.5**: Registro nuevo con campos opcionales null (toMap)
- DADO que creo una Mascota nueva SIN foto:
  ```dart
  Mascota(
    id: 'masc-4',
    nombre: 'Luna',
    foto: null,  // explícitamente null
  )
  ```
- CUANDO se ejecuta `toMap()`
- ENTONCES el Map debe incluir:
  ```dart
  {
    'id': 'masc-4',
    'nombre': 'Luna',
    'foto': null,  // key presente con valor null
  }
  ```

**AC-007.6**: UI maneja null en MascotaDetailPage
- DADO que cargo un registro viejo sin foto
- CUANDO navego a MascotaDetailPage
- ENTONCES:
  - El header muestra placeholder (Icons.pets)
  - NO hay crash por null pointer
  - Los demás datos se muestran correctamente

**AC-007.7**: UI maneja null en PropietarioDetailPage
- DADO que cargo un registro viejo sin dni ni direccion
- CUANDO navego a PropietarioDetailPage
- ENTONCES:
  - DNI muestra "Sin datos"
  - Dirección muestra "Sin datos"
  - NO hay crash por null pointer

**AC-007.8**: Edición de registro viejo (si existe modo edit)
- DADO que abro el formulario de edición de una mascota sin foto
- CUANDO visualizo el formulario
- ENTONCES el VeteImagePicker muestra "Agregar foto" (estado inicial vacío)
- CUANDO agrego una foto y guardo
- ENTONCES el campo foto se actualiza en Hive
- Y el registro viejo ahora tiene el nuevo campo

**Validaciones**:
- ✅ fromMap con key faltante debe asignar null (NO crash)
- ✅ toMap debe incluir keys de nuevos campos (incluso si valor es null)
- ✅ UI debe manejar null con placeholders

**Testing Strategy** (Strict TDD):
```dart
// test/features/mascotas/data/models/mascota_collection_test.dart
group('Backwards Compatibility', () {
  test('fromMap con map SIN foto retorna foto null', () {
    final mapSinFoto = {
      'id': 'test-1',
      'nombre': 'Test',
      // SIN 'foto' key
    };

    final mascota = MascotaCollection.fromMap(mapSinFoto);

    expect(mascota.foto, isNull);
    expect(mascota.nombre, 'Test');  // otros campos OK
  });

  test('toMap con foto null incluye key foto', () {
    final mascota = Mascota(id: 'test-2', nombre: 'Test2', foto: null);
    final collection = MascotaCollection(/* ... */);

    final map = collection.toMap();

    expect(map.containsKey('foto'), isTrue);
    expect(map['foto'], isNull);
  });

  // Similar para Propietario dni/direccion
});
```

**Datos Técnicos**:
- Implementación fromMap:
  ```dart
  factory MascotaCollection.fromMap(Map map) => MascotaCollection(
    // ... otros campos
    foto: map['foto'] as String?,  // ✅ Safe cast, null si key falta
    fechaNacimiento: map['fechaNacimiento'] != null
        ? DateTime.parse(map['fechaNacimiento'])
        : null,  // ✅ Explicit null check
  );
  ```

- Implementación toMap:
  ```dart
  Map<String, dynamic> toMap() => {
    // ... otros campos
    'foto': foto,  // ✅ Incluye key incluso si null
    'fechaNacimiento': fechaNacimiento?.toIso8601String(),  // ✅ Null-safe
  };
  ```

---

## 3. User Scenarios (Casos de Uso Completos)

### Escenario 1: Veterinario Registra Mascota con Foto y Fecha Nacimiento

**Actor**: Veterinario  
**Precondición**: Usuario autenticado, propietario ya existe  

**Flujo Principal**:
1. Veterinario navega a "Mascotas" → "Nueva Mascota"
2. Sistema muestra mascota_form_page
3. Veterinario completa:
   - Nombre: "Max"
   - Especie: "Perro"
   - Raza: "Golden Retriever"
   - Sexo: "Macho"
   - Peso: 25kg
   - **Fecha Nacimiento**: toca campo → DatePicker → selecciona 15/03/2018
   - **Foto**: toca "Agregar foto" → selecciona imagen 2MB → ve preview comprimido
   - Propietario: selecciona de lista
4. Veterinario presiona "Guardar"
5. Sistema valida datos
6. Sistema comprime foto (800x800px, quality 85%) → base64
7. Sistema guarda mascota en Hive con todos los campos
8. Sistema navega a detalle de mascota
9. Veterinario ve foto en header y fecha en "Información Básica"

**Postcondición**: Mascota creada con foto base64 y fecha en Hive

**Flujo Alternativo 1A - Foto muy grande**:
3a. Veterinario selecciona imagen de 5MB
3b. Sistema muestra SnackBar "La imagen debe ser menor a 2MB"
3c. Foto NO se agrega, vuelve a paso 3

**Flujo Alternativo 1B - Fecha futura**:
3a. Veterinario intenta seleccionar fecha futura en DatePicker
3b. DatePicker no permite (lastDate = hoy)
3c. Veterinario selecciona fecha válida

---

### Escenario 2: Recepcionista Registra Propietario con DNI y Dirección

**Actor**: Recepcionista  
**Precondición**: Usuario autenticado  

**Flujo Principal**:
1. Recepcionista navega a "Propietarios" → "Nuevo Propietario"
2. Sistema muestra propietario_form_page
3. Recepcionista completa:
   - Nombre: "María"
   - Apellido: "González"
   - Teléfono: "1156781234"
   - Email: "maria@example.com"
   - **DNI**: "12345678" (8 dígitos)
   - **Dirección**: "Av. Corrientes 1234\nPiso 5, Depto A\nCABA"
4. Recepcionista presiona "Guardar"
5. Sistema valida DNI (regex OK)
6. Sistema guarda propietario en Hive
7. Sistema navega a lista de propietarios
8. Recepcionista ve nuevo propietario en lista

**Postcondición**: Propietario creado con DNI y dirección

**Flujo Alternativo 2A - DNI inválido**:
3a. Recepcionista ingresa "ABC123" en DNI
4a. Sistema muestra error "DNI debe contener solo números"
4b. Recepcionista corrige a "1234567"
4c. Continúa en paso 5

**Flujo Alternativo 2B - DNI opcional vacío**:
3a. Recepcionista deja DNI vacío
4a. Sistema NO muestra error (campo opcional)
5a. Sistema guarda propietario con dni = null
5b. Continúa en paso 7

---

### Escenario 3: Usuario Ve Detalle de Propietario con Mascotas Asociadas

**Actor**: Veterinario o Recepcionista  
**Precondición**: Propietario existe con 2 mascotas asociadas  

**Flujo Principal**:
1. Usuario navega a "Propietarios" (lista)
2. Sistema muestra lista de propietarios
3. Usuario toca tarjeta de "María González"
4. Sistema navega a `/propietarios/{id}`
5. Sistema carga propietario (AsyncValue.loading → data)
6. Sistema muestra PropietarioDetailPage con:
   - VeteAppBar "Detalle de Propietario"
   - Card "Datos Personales":
     - Nombre: "María González"
     - DNI: "12345678"
     - Teléfono: "1156781234"
     - Email: "maria@example.com"
     - Dirección: "Av. Corrientes 1234\nPiso 5, Depto A\nCABA" (multiline)
   - Card "Mascotas":
     - "Max" (Perro) - Chip "Activo" (verde)
     - "Luna" (Gato) - Chip "Dado de baja" (rojo)
7. Usuario toca "Max"
8. Sistema navega a MascotaDetailPage(mascotaId: 'max-id')

**Postcondición**: Usuario visualiza datos completos del propietario y puede navegar a mascotas

**Flujo Alternativo 3A - Sin DNI/Dirección (registro viejo)**:
6a. Propietario tiene dni = null, direccion = null
6b. Sistema muestra:
   - DNI: "Sin datos" (gris, italic)
   - Dirección: "Sin datos" (gris, italic)
6c. Continúa en paso 7

**Flujo Alternativo 3B - Sin mascotas asociadas**:
6a. Propietario NO tiene mascotas
6b. Sistema muestra en Card "Mascotas":
   - Ícono Icons.pets_outlined (gris)
   - Texto "Sin mascotas asociadas"
6c. No hay lista para tocar

---

### Escenario 4: Sistema Carga Registro Viejo sin Nuevos Campos

**Actor**: Sistema (background process)  
**Precondición**: Existe registro Mascota en Hive creado antes de feature (sin foto)  

**Flujo Principal**:
1. Usuario abre app
2. Sistema inicializa Hive
3. Sistema lee box 'mascotas'
4. Sistema encuentra registro con Map:
   ```dart
   {
     'id': 'old-1',
     'nombre': 'Firulais',
     'especie': 'perro',
     // SIN 'foto' ni 'fechaNacimiento'
   }
   ```
5. Sistema ejecuta `MascotaCollection.fromMap(map)`
6. fromMap detecta keys faltantes:
   - `map['foto']` retorna null
   - `map['fechaNacimiento']` retorna null
7. Sistema construye Mascota entity con foto = null, fechaNacimiento = null
8. Sistema retorna entity sin crash
9. Usuario navega a detalle de "Firulais"
10. Sistema muestra:
    - Header con placeholder Icons.pets (sin foto)
    - "Fecha de Nacimiento": campo no visible o "Sin datos"

**Postcondición**: Registro viejo carga correctamente, campos nuevos = null

**Criterio de Éxito**: Sin crash, sin null pointer exceptions

---

## 4. Validaciones y Reglas de Negocio

### Validación VN-001: Fecha de Nacimiento
- **Regla**: Fecha debe ser pasada (no futura)
- **Implementación**: DatePicker con `lastDate: DateTime.now()`
- **Error**: No aplica (restricción en UI)

### Validación VN-002: Fecha de Nacimiento - Antigüedad
- **Regla**: Fecha debe ser >= 1900
- **Implementación**: DatePicker con `firstDate: DateTime(1900)`
- **Error**: No aplica (restricción en UI)

### Validación VN-003: Foto - Tamaño Máximo
- **Regla**: Archivo original < 2MB antes de compresión
- **Implementación**: VeteImagePicker valida `bytes.length < 2 * 1024 * 1024`
- **Error**: SnackBar "La imagen debe ser menor a 2MB"

### Validación VN-004: Foto - Formato
- **Regla**: Archivo debe ser imagen decodificable
- **Implementación**: package `image` intenta decodificar
- **Error**: SnackBar "Formato no soportado" si decodeImage retorna null

### Validación VN-005: DNI - Formato
- **Regla**: Solo dígitos, 7 u 8 caracteres
- **Implementación**: Regex `^\d{7,8}$`
- **Error**: "DNI debe contener solo números (7 u 8 dígitos)"

### Validación VN-006: DNI - Longitud
- **Regla**: Exactamente 7 u 8 dígitos
- **Implementación**: Regex `^\d{7,8}$`
- **Error**: "DNI debe tener 7 u 8 dígitos"

### Validación VN-007: Campos Opcionales
- **Regla**: Fecha, foto, DNI, dirección pueden ser null
- **Implementación**: FormControl sin Validators.required
- **Error**: No aplica (permitido)

---

## 5. Mensajes de Error

### ME-001: Foto muy grande
- **Trigger**: Imagen original > 2MB
- **Mensaje**: "La imagen debe ser menor a 2MB"
- **Tipo**: SnackBar
- **Color**: VeteColors.error (#C34043)
- **Duración**: 3 segundos

### ME-002: Formato de imagen inválido
- **Trigger**: Archivo no decodificable como imagen
- **Mensaje**: "Formato no soportado"
- **Tipo**: SnackBar
- **Color**: VeteColors.error
- **Duración**: 3 segundos

### ME-003: DNI con letras/símbolos
- **Trigger**: DNI contiene no-dígitos
- **Mensaje**: "DNI debe contener solo números (7 u 8 dígitos)"
- **Tipo**: Text debajo del campo
- **Color**: VeteColors.error
- **Display**: Permanente hasta corregir

### ME-004: DNI longitud incorrecta
- **Trigger**: DNI tiene < 7 o > 8 dígitos
- **Mensaje**: "DNI debe tener 7 u 8 dígitos"
- **Tipo**: Text debajo del campo
- **Color**: VeteColors.error
- **Display**: Permanente hasta corregir

### ME-005: Error al cargar propietario
- **Trigger**: AsyncError en provider
- **Mensaje**: "Error al cargar propietario"
- **Detalles**: Mostrar error.toString() (pequeño, gris)
- **Acción**: Botón "Reintentar"

### ME-006: Propietario no encontrado
- **Trigger**: Provider retorna null
- **Mensaje**: "Propietario no encontrado"
- **Tipo**: Centrado en página
- **Acción**: Botón "Volver"

---

## 6. Dependencias Externas

### DEP-001: image_picker
- **Versión**: ^1.0.0
- **Propósito**: File picker nativo para seleccionar imágenes
- **Plataforma**: Web, Android, iOS
- **Configuración**: Sin config adicional (web funciona out-of-box desde v1.0.0)

### DEP-002: image
- **Versión**: ^4.1.0
- **Propósito**: Decodificar, redimensionar, comprimir imágenes
- **Uso**: 
  - `decodeImage(bytes)` - decodificar
  - `copyResize(image, width, height)` - redimensionar
  - `encodeJpg(image, quality)` - comprimir
- **Configuración**: Sin config

### DEP-003: dart:convert (built-in)
- **Propósito**: Base64 encoding/decoding
- **Uso**:
  - `base64Encode(bytes)` - codificar
  - `base64Decode(string)` - decodificar

---

## 7. Acceptance Testing Checklist

### Funcional
- [ ] AC-001.1 a AC-001.7: DatePicker completo (7 tests)
- [ ] AC-002.1 a AC-002.10: VeteImagePicker completo (10 tests)
- [ ] AC-003.1 a AC-003.8: Validación DNI completo (8 tests)
- [ ] AC-004.1 a AC-004.5: Campo dirección completo (5 tests)
- [ ] AC-005.1 a AC-005.3: Display foto en header (3 tests)
- [ ] AC-006.1 a AC-006.12: PropietarioDetailPage completo (12 tests)
- [ ] AC-007.1 a AC-007.8: Backwards compatibility (8 tests)

### No Funcional
- [ ] NFR-001: Backwards compatibility verificada (tests + manual QA)
- [ ] NFR-002: Web compatibility verificada (Chrome, Firefox)
- [ ] NFR-003: Performance - 20 fotos < 10MB total
- [ ] NFR-004: UX - Sin "null" text visible, placeholders OK
- [ ] NFR-005: Validación DNI funcional

### Estética Kanagawa
- [ ] VeteAppBar en PropietarioDetailPage (logo + título)
- [ ] VeteCard con surface color (#1F1F28)
- [ ] VeteChip en lista mascotas (success/error)
- [ ] Border-radius VeteRadii.md (12px) en cards
- [ ] Spacing VeteSpacing.lg entre secciones
- [ ] Colores text: primary (#C5C9C5), secondary (#727169)
- [ ] Sin hardcoded colors (solo VeteColors)

---

## 8. Out of Scope (Explicit Exclusions)

### Fuera de Alcance - MVP
- ❌ Edición de foto existente (solo agregar/remover)
- ❌ Múltiples fotos por mascota (galería)
- ❌ Compresión dinámica basada en tamaño final
- ❌ Validación DNI con API RENAPER
- ❌ Autocompletado de dirección con geolocalización
- ❌ Búsqueda de propietarios por DNI
- ❌ Export/import de fotos a archivos locales
- ❌ Lazy loading de imágenes en listas (optimización futura)

### Fuera de Alcance - Otras Features
- ❌ Historia Clínica (próximo módulo)
- ❌ Turnos (próximo módulo)
- ❌ Reportes con foto
- ❌ Autenticación y roles (módulo Usuarios)

---

## 9. Success Metrics

### Métricas Funcionales
- ✅ 100% acceptance criteria met (53 ACs total)
- ✅ 0 crashes al cargar registros viejos
- ✅ 0 null pointer exceptions en UI

### Métricas Técnicas
- ✅ 100% tests passing (Strict TDD)
- ✅ Flutter analyze: 0 warnings
- ✅ Test coverage domain layer: 100%
- ✅ Test coverage widgets: > 80%

### Métricas Performance
- ✅ Compresión foto: 2000x2000 (4MB) → 800x800 (~200KB) en < 3s
- ✅ Form submission con foto: < 3s
- ✅ Detail page load con foto: < 2s
- ✅ 20 fotos en Hive: < 10MB total

### Métricas UX
- ✅ Sin "null" text visible en UI
- ✅ Placeholders en español claros
- ✅ Mensajes de error descriptivos
- ✅ Preview de foto antes de guardar funcional

---

## 10. Dependencies on Other Work

### Bloqueos (Must Complete First)
- ✅ Proposal aprobada (02-proposal.md) - DONE
- ⚠️ Dependencies instaladas (image_picker, image) - PENDING
- ⚠️ PropietarioDetailPage requiere nuevo provider:
  - `getMascotasByPropietarioIdProvider(String propietarioId)` - NUEVO

### Dependencias Técnicas
- ✅ Hive configurado - DONE
- ✅ Riverpod providers - DONE
- ✅ go_router configurado - DONE
- ✅ Kanagawa theme (VeteColors, VeteSpacing, VeteRadii) - DONE
- ✅ MascotaInfoCard widget - DONE (reutilizable)
- ✅ VeteAppBar widget - DONE
- ✅ VeteChip widget - DONE

---

## 11. Next Steps

### Immediate (if approved)
1. **User Review**: Validar esta especificación
2. **sdd-design**: Diseño técnico detallado
   - Diagramas de clases
   - Flujo de datos (user input → compression → base64 → Hive)
   - VeteImagePicker internal architecture
   - PropietarioDetailPage component tree

### Post-Design
3. **sdd-tasks**: Descomposición en tareas atómicas TDD
4. **sdd-apply**: Implementación (Strict TDD: test FIRST)
5. **sdd-verify**: Validación contra esta spec
6. **sdd-archive**: Cierre y learnings

---

**Especificación generada**: 2026-08-04  
**Estado**: ⏳ Pending User Approval  
**Próxima fase**: sdd-design (si se aprueba)  
**Total Acceptance Criteria**: 53  
**Total Requirements**: 7 (REQ-001 a REQ-007)

---

_Esta especificación fue generada siguiendo el protocolo SDD. Todos los requisitos funcionales están documentados con escenarios BDD (Dado/Cuando/Entonces) y criterios de aceptación verificables._
