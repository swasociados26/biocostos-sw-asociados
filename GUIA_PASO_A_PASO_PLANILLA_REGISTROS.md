# Armar la planilla que recibe los registros (paso a paso)

Resultado: cada persona que se registra por primera vez en BioCostos aparece como una fila nueva (fecha, nombre, mail, teléfono) en una planilla de Google tuya. La descargás como Excel cuando quieras y es tu base de datos de clientes.

## Parte 1 – Crear la planilla
1. Entrá a https://sheets.google.com con swasociados26@gmail.com.
2. Tocá "En blanco" (planilla nueva). Arriba a la izquierda, donde dice "Hoja de cálculo sin título", escribí: Registros BioCostos.
3. En la fila 1 escribí, una palabra por celda, de la A a la G:
   fecha | nombre | email | telefono | consentimiento | version_aviso | version_app
4. Abajo a la izquierda tocá el signo + para crear una segunda hoja. Hacé clic derecho sobre su nombre, "Cambiar nombre" y escribí exactamente: Version
5. En la hoja Version, columna A, escribí en las filas 1 a 4: version, urlWindows, urlAndroid, notas. (La columna B queda vacía por ahora.)

## Parte 2 – Pegar el script
6. Volvé a la primera hoja (Registros). Menú superior: Extensiones > Apps Script. Se abre otra pestaña.
7. Borrá todo el código que aparezca y pegá el script completo de docs/REGISTRO_Y_PRIVACIDAD.md (o el que te pasé por el chat).
8. Tocá el ícono del disquete (Guardar). Si pide un nombre de proyecto, escribí BioCostos.

## Parte 3 – Publicarlo
9. Arriba a la derecha: Implementar > Nueva implementación.
10. Al lado de "Seleccionar tipo" tocá el engranaje y elegí "Aplicación web".
11. Descripción: BioCostos. Ejecutar como: Yo. Quién tiene acceso: Cualquier persona.
12. Tocá Implementar. Google pide autorizar: "Autorizar acceso" > elegí tu cuenta > si aparece "Google no verificó esta app", tocá "Configuración avanzada" > "Ir a BioCostos (no seguro)" > "Permitir". Es tu propio script.
13. Aparece la "URL de la aplicación web". Empieza con https://script.google.com/macros/s/... Copiala (botón Copiar).

## Parte 4 – Conectarla a la app
14. En GitHub abrí el archivo lib/services/registro_service.dart y tocá el lápiz.
15. Buscá la línea:  static const String urlRegistro = '';
    y pegá la URL entre las comillas simples.  Ejemplo:  static const String urlRegistro = 'https://script.google.com/macros/s/AKfy.../exec';
16. Commit changes. Se compila de nuevo.

## Parte 5 – Probar
17. Instalá la versión nueva, registrate con datos de prueba y mirá la planilla: tiene que aparecer una fila nueva en pocos segundos.
18. Para tener el Excel: en la planilla, Archivo > Descargar > Microsoft Excel (.xlsx).

## Si no aparece nada
- Revisá que la URL termine en /exec y esté entre comillas.
- Revisá que en el script la clave (CLAVE) sea igual a la de registro_service.dart.
- Si cambiás el script, hay que volver a Implementar > Administrar implementaciones > editar (lápiz) > Versión: Nueva versión > Implementar.
- La app solo envía el registro la primera vez (y reintenta si no había internet).
