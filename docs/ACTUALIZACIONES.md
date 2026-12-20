# Cómo publicar una actualización (aviso automático dentro de la app)

La app, al iniciar sesión y con internet, consulta la hoja "Version" de la planilla de SW ASOCIADOS. Si ahí figura una versión más nueva que la instalada, muestra "Hay una versión nueva" con un botón "Descargar ahora".

## Cada vez que hagas una actualización
1. En el proyecto subí la versión en dos lugares: `lib/version.dart` (kVersionApp, por ejemplo '1.2.0') y la línea `version:` de `pubspec.yaml` (por ejemplo 1.2.0+3).
2. Compilá (GitHub Actions o los scripts) y descargá `BioCostos-Windows.zip` y `BioCostos-Android.apk`.
3. Subí los dos archivos a un lugar con enlace público (por ejemplo Google Drive: botón derecho, Compartir, "Cualquier persona con el enlace"). Copiá los dos enlaces. Tienen que empezar con https://
4. En la planilla, hoja "Version", columna B: version (ej. 1.2.0), urlWindows, urlAndroid y notas (una frase con las novedades).
5. Listo: a quien abra la app con internet le aparece el aviso. No hace falta tocar el script.

## Lo que hace y lo que no
- Avisa y descarga con un toque. En Android se descarga el APK y se abre para instalar; en Windows se descarga el zip y hay que descomprimirlo.
- No instala solo en segundo plano: eso solo lo hacen las tiendas (Google Play y Microsoft Store). Ver docs/REGISTRO_Y_PRIVACIDAD.md y la conversación sobre firma y tiendas.
- Los datos de cada persona (determinaciones, listas, obras sociales, configuración) quedan en su equipo y se conservan al actualizar.
