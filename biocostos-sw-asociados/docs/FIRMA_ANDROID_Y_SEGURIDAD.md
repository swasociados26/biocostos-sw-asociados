# Firma estable de Android, seguridad y protección del código

## 1. Por qué hace falta una firma propia
Hoy, cada compilación de GitHub firma el APK con una clave de depuración distinta. Android no deja actualizar una app instalada con otra firma: hay que desinstalar la anterior y se pierden los datos. Con una clave propia y siempre la misma, el APK se puede actualizar y es el requisito para publicar en Google Play.

## 2. Crear la clave (una sola vez, en tu PC con Windows)
1. Abrí PowerShell.
2. Ejecutá (ajustá la ruta si Android Studio está en otro lugar):
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore biocostos.jks -keyalg RSA -keysize 2048 -validity 10000 -alias biocostos
3. Te pide una contraseña (usá una larga y única, NO una fecha de nacimiento) y tus datos: nombre y apellido o SW ASOCIADOS, país AR.
4. Se crea el archivo biocostos.jks. GUARDALO en dos lugares seguros (pendrive y nube privada) junto con las contraseñas. Si lo perdés, no se pueden actualizar más las apps ya instaladas.
5. Convertilo a texto para GitHub:
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("biocostos.jks")) | Set-Clipboard
6. En GitHub: Settings > Secrets and variables > Actions > New repository secret. Creá estos cuatro:
   - ANDROID_KEYSTORE_BASE64  (pegá lo copiado)
   - ANDROID_KEYSTORE_PASSWORD (la contraseña del paso 3)
   - ANDROID_KEY_ALIAS  (biocostos)
   - ANDROID_KEY_PASSWORD (la misma contraseña del paso 3)
7. Compilá. En el paso "Firma estable de Android" tiene que decir "Firma estable aplicada".
8. La primera vez hay que desinstalar la versión anterior del celular; desde ahí las actualizaciones se instalan encima.

## 3. Qué se puede y qué no se puede garantizar
- Ninguna app puede asegurar que "ningún dispositivo" la marque como sospechosa: los antivirus y SmartScreen deciden por firma digital y reputación.
- Lo que más ayuda: firma estable (Android), publicar en Google Play y en Microsoft Store (ahí las firma la tienda), y mantener siempre el mismo autor y los mismos archivos.
- Windows: sin firma digital o tienda, aparece el aviso de SmartScreen ("Más información", "Ejecutar de todas formas").

## 4. Protección del código
- El código fuente tiene autoría "SW ASOCIADOS" en cada archivo, un archivo LICENSE y un NOTICE.
- La versión de Android se compila ofuscada: el APK no expone nombres claros del programa. Los símbolos para interpretar errores se guardan como archivo de la compilación ("biocostos-simbolos-android").
- Ninguna protección es "inviolable": solo se puede dificultar la copia. Lo más efectivo: repositorio PRIVADO con verificación en dos pasos, no compartir el código, licencia por cliente y control de acceso.
- Nunca pongas contraseñas dentro del programa o del repositorio: quedan a la vista de quien lo abra. Guardalas en un administrador de contraseñas.
- Copias de seguridad del código: comprimirlas con 7-Zip en formato .7z o .zip con cifrado AES-256 y una contraseña larga.
- Mientras el repositorio estuvo público, el código pudo ser descargado por cualquiera. Pasarlo a privado evita nuevas copias, pero no borra las ya hechas.
