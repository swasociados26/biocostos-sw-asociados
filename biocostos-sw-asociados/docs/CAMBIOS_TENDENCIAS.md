# Cambios de esta versión

## Datos que ahora se guardan (antes se perdían al cerrar la app)
Determinaciones, configuración (costos fijos, CCE, volumen, contingencia, días de cobro, débitos, inflación) e
incidentes de contingencia se guardan en la carpeta de documentos de la app:
`biocostos_determinaciones.json`, `biocostos_config.json`, `biocostos_incidentes.json`.
(`lib/main.dart`, `lib/models/models.dart`)

## Fórmulas corregidas
- Punto de equilibrio (`Determinacion.puntoEquilibrio`): ahora incluye la contingencia sobre todo el costo y da
  resultado 0 en ese punto (antes daba pérdida).
- Inflación de insumos en Previsiones y en la exportación a Excel: ahora es compuesta (antes lineal).

## Relaciones de precios
- Comparador de listas: muestra todos los productos de ambas listas (también los que están solo en una),
  empareja por código o por nombre normalizado (sin tildes ni signos).
- Importación de Excel: toma todas las hojas del archivo (antes solo la hoja con más filas).
- El Catálogo se refresca con las determinaciones creadas desde el tablero NBU.

## Obras sociales (pestaña nueva "Obras soc.")
Valor del UB, % de débito, plazo y forma de pago, con importación CSV/XLSX/PDF
(`lib/screens/obras_sociales_screen.dart`, archivo `biocostos_obras_sociales_pagos.json`).

## Catálogo
- "Elegir de la lista de precios" en Kit único y en cada reactivo del Multirreactivo.
- Modo NBU / Obra social: elige la obra social (valor UB y débito), busca la práctica en el nomenclador
  y muestra una vista previa de rentabilidad (nominal y real).

## Tendencias (4 pestañas)
- Resumen: KPIs, composición del costo, proyección mensual, punto de equilibrio global, compra mensual de reactivos,
  margen objetivo.
- Evolución: valor del UB vs inflación, precio de cada insumo por proveedor, ranking de aumentos de insumos,
  tendencia del margen promedio (se registra sola cada mes).
- Obras sociales: margen nominal y real por determinación, UB mínimo para el margen objetivo, resumen ponderado
  por volumen, matriz contra todas las obras sociales, comparación de lo que paga cada una (neto y real).
- Simulador: qué pasa con el margen si suben los reactivos o cambia el valor del UB.

## Códigos del nomenclador
`lib/models/nomenclador_nbu.dart` corregido (475 hemograma, 412 glucemia, etc.).

## Registro y marca (esta versión)
- Ingreso nuevo: nombre, mail y teléfono obligatorios + aceptación del aviso de privacidad. Sin contraseña (la anterior se guardaba en texto plano; el archivo viejo se elimina al abrir).
- El registro se envía a una planilla de Google (ver docs/REGISTRO_Y_PRIVACIDAD.md). Ya no se envían costos, aranceles ni márgenes.
- Autor "SW ASOCIADOS" en los datos del programa de Windows, en el nombre de la ventana, en la pantalla de ingreso y en la descripción del proyecto. Android se llama "BioCostos".
- Guía de instalación para los testers: docs/GUIA_TESTERS.md

## Catálogo: rentabilidad por obra social (v4)
- Cada determinación del Catálogo muestra "Rentabilidad por obra social": con las UB de la práctica y el valor de UB, débito y plazo de cada obra social cargada, calcula cuánto cobra y el margen nominal y real.
- Las UB salen del nomenclador (por el código al inicio del nombre) o se escriben en el casillero "UB" de la ficha.
- En el formulario, modo NBU / Obra social, la vista previa muestra el margen con todas las obras sociales.
- Aviso de privacidad versión 2026-12-v2.

## Versión 5
- Contraseña de ingreso (guardada solo en el equipo, protegida con PBKDF2-HMAC-SHA256 y sal; no se guarda en texto plano). Quien ya estaba registrado crea su contraseña al abrir. "Olvidé mi contraseña" borra todos los datos del equipo y pide registrarse de nuevo.
- Catálogo: al escribir el nombre o código de una práctica, la app detecta la práctica en el nomenclador (UB) y busca en la lista de precios activa los reactivos que coinciden; si no hay precio cargado, completa el del mejor resultado (se puede cambiar). También lee las determinaciones por kit de la presentación cuando figuran.
- Cada determinación guarda ahora: proveedor (lista de la que salió el reactivo), UB y precio contado. En su ficha se ve el comparativo "Contado vs. obras sociales" con margen nominal, margen real y diferencia en puntos contra el contado.
- Botón "Aumentos %" (Catálogo): % mensual de cada lista de precios, del valor del UB (general y por obra social) y del precio contado. Se usan en Tendencias > Proyección.
- Calculadora de precio (ícono de calculadora en el Catálogo): se escribe el código (por ejemplo 412); toma el reactivo de la lista de precios, calcula el costo real, el precio sugerido de cobro para un margen objetivo, la rentabilidad real con contado y con cada obra social, compara listas de distintos proveedores y puede guardar la práctica en el Catálogo.
- Alertas de analitos no rentables (además del semáforo): aviso en el Catálogo, marca en cada ficha y tarjeta de alertas en Tendencias > Resumen. Se evalúa el peor método de cobro de cada analito con margen real.
- Tendencias: nueva pestaña "Proyección" (costos y márgenes mes a mes con los aumentos), "Diferencia por método de cobro" (barras por determinación) y columna "Contado" en la matriz.
- Aviso de privacidad versión 2026-12-v3.

## Versión 1.1.0
- Se quitó la etiqueta "Versión de prueba" de la pantalla de ingreso; el pie muestra la versión instalada.
- Exportar a Excel ahora abre el cuadro "Guardar como" para elegir carpeta y nombre (antes abría la ventana de compartir).
- Aviso automático de versión nueva (necesita internet): ver docs/ACTUALIZACIONES.md.
- Mensajes más claros al crear la contraseña.

## Versión 1.2.0
- Excel nuevo (Syncfusion XlsIO): hojas Resumen (KPIs y semáforo), Costos por práctica, Obras sociales vs contado, Ganancia (mensual, semestral y anual), Flujo de caja (12 meses), Gráficos (4 gráficos) y Parámetros e incidentes. Colores verde / amarillo / rojo y diferencia en puntos entre obras sociales y contado.
- Previsiones: el número grande de cada mes ahora dice "GANANCIA DEL MES" o "PÉRDIDA DEL MES" y su fórmula (cobranza líquida − egresos totales).
- Listas de precios: se puede elegir cualquiera de todas las listas cargadas (sin límite) en el Catálogo y en el formulario de cada práctica; se puede editar el nombre y el período de cada lista.
- Los precios de las listas ya no se redondean: se cargan tal cual figuran y se muestran con 2 decimales.
- Guías: docs/GUIA_PASO_A_PASO_PLANILLA_REGISTROS.md y docs/HOJA_DE_RUTA_COMERCIAL.md

## Seguridad y autoría (versión 1.2.0)
- Todos los archivos del programa llevan la autoría "SW ASOCIADOS"; se agregaron LICENSE y NOTICE.txt (licencia propietaria).
- Android se compila ofuscado y con firma estable si se configuran los Secrets de GitHub (ver docs/FIRMA_ANDROID_Y_SEGURIDAD.md).
