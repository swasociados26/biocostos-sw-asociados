# Pestaña "Tendencias" (nueva)

Archivos nuevos: `lib/screens/tendencias_screen.dart`, `lib/models/nomenclador_bioquimico.dart`.
Archivo modificado: `lib/main.dart` (agrega la pestaña "Tendencias" a la barra inferior).

- Resumen: KPIs y composición del costo real por determinación.
- Evolución: valor del UB vs. inflación acumulada (carga mensual manual) y precio de cada insumo por proveedor según las listas cargadas en el Catálogo.
- Obras sociales: margen nominal y real (con inflación y plazo de cobro) por determinación y matriz contra todas las obras sociales con valor UB.

Archivos que crea en la carpeta de documentos de la app: `biocostos_historial_mensual.json` y `biocostos_ub_determinaciones.json`.

# Corrección de códigos en `lib/models/nomenclador_nbu.dart`
Las 10 prácticas de `CatalogoNBU.practicasBase` tenían códigos y UB que no coincidían con el nomenclador completo
(por ejemplo 412 figuraba como hemograma y 475 como glucemia). Ahora usan los mismos códigos y UB que el tablero NBU:
475 hemograma (5), 412 glucemia (2), 902 uremia (2), 192 creatinina (3), 174 colesterol total (2), 876 triglicéridos (2,5),
711 orina completa (5), 771 TP/Quick (3), 481 hepatograma (6), 865 TSH (9).
