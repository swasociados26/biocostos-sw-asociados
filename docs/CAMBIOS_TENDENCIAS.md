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
