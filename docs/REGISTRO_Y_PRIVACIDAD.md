# Registro de usuarios de prueba (nombre, mail y teléfono → planilla de Google)

## Cómo funciona
1. Al abrir la app por primera vez, la persona completa nombre, mail y teléfono (obligatorios) y tilda la aceptación del aviso de privacidad.
2. La app guarda el registro en el equipo y lo envía a una planilla de Google de SW ASOCIADOS.
3. Podés descargar la planilla como Excel cuando quieras (Archivo → Descargar → Microsoft Excel).
4. La app NO envía costos, precios, aranceles ni datos de pacientes. Lo que se carga queda en el equipo.

## Armar la planilla (una sola vez, 10 minutos)
1. Entrá con swasociados26@gmail.com a Google Drive → Nuevo → Hojas de cálculo de Google. Nombre: "Registros BioCostos".
2. En la fila 1 escribí estos títulos, uno por columna (A a G):
   fecha | nombre | email | telefono | consentimiento | version_aviso | version_app
   Después creá una segunda hoja (pestaña abajo, signo +) llamada exactamente: Version. En la columna A escribí version, urlWindows, urlAndroid y notas (una por fila, filas 1 a 4). La columna B se completa cuando publiques una actualización (ver docs/ACTUALIZACIONES.md).
3. Menú Extensiones → Apps Script. Borrá lo que haya y pegá este código:

```javascript
const CLAVE = 'swa-da97301608c3106d'; // debe ser igual a la clave de lib/services/registro_service.dart

function limpiar(v) {
  v = String(v || '').trim().substring(0, 200);
  return /^[=+\-@]/.test(v) ? "'" + v : v; // evita que la planilla interprete fórmulas
}

function json(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}

// Recibe los registros (nombre, mail, teléfono) y los agrega a la primera hoja.
function doPost(e) {
  try {
    const p = e.parameter;
    if (p.clave !== CLAVE) return ContentService.createTextOutput('no autorizado');
    const hoja = SpreadsheetApp.getActiveSpreadsheet().getSheets()[0];
    hoja.appendRow([
      new Date(),
      limpiar(p.nombre),
      limpiar(p.email),
      limpiar(p.telefono),
      limpiar(p.consentimiento),
      limpiar(p.versionAviso),
      limpiar(p.versionApp),
    ]);
    return ContentService.createTextOutput('ok');
  } catch (err) {
    return ContentService.createTextOutput('error');
  }
}

// Informa cuál es la última versión de la app (hoja "Version", valores en la columna B).
function doGet(e) {
  try {
    const p = e.parameter;
    if (p.clave !== CLAVE || p.accion !== 'version') return json({});
    const hoja = SpreadsheetApp.getActiveSpreadsheet().getSheetByName('Version');
    if (!hoja) return json({});
    const v = hoja.getRange('B1:B4').getValues();
    return json({
      version: String(v[0][0]).trim(),
      urlWindows: String(v[1][0]).trim(),
      urlAndroid: String(v[2][0]).trim(),
      notas: String(v[3][0]).trim(),
    });
  } catch (err) {
    return json({});
  }
}
```

4. Botón Implementar → Nueva implementación → ícono de engranaje → "Aplicación web".
   - Ejecutar como: Yo (swasociados26@gmail.com)
   - Quién tiene acceso: Cualquier persona
   Tocá Implementar y autorizá los permisos que pide Google.
5. Copiá la "URL de la aplicación web" (empieza con https://script.google.com/macros/s/...).
6. En GitHub, abrí el archivo lib/services/registro_service.dart, tocá el lápiz y pegá la URL entre las comillas de:
   static const String urlRegistro = '';
   Guardá con "Commit changes". Se vuelve a compilar la app.
7. Probá registrándote vos: tiene que aparecer una fila nueva en la planilla.

Seguridad de la planilla: activá la verificación en dos pasos de la cuenta, no compartas la planilla y no uses la clave en otro lugar. Si alguien envía datos falsos, cambiá la clave en el script y en la app.
Si el repositorio es público mientras se compila, la URL y la clave quedan visibles: al terminar pasalo a privado y, si querés, cambiá la clave.

## Para revisar con tu abogado (no es asesoramiento legal)
- Texto del aviso: lib/screens/aviso_privacidad.dart (versión 2026-12-v2). Si lo cambiás, cambiá también la versión en registro_service.dart.
- Inscripción de la base de datos en el Registro Nacional de Bases de Datos Personales de la AAIP: confirmar si corresponde a esta base y cuándo.
- Transferencia internacional: la planilla está en servidores de Google fuera de la Argentina; el aviso lo menciona. Confirmar si hace falta algo más.
- Responder pedidos de acceso, rectificación o supresión (por mail) y borrar la fila correspondiente.
- Conservar los datos solo mientras dure la prueba y borrarlos si ya no se usan.

## Texto del aviso de privacidad
Ver lib/screens/aviso_privacidad.dart.
