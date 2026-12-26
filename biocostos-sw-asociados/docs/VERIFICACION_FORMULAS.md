# Verificación de fórmulas (modelo de costos de la app)

Verificado con datos de ejemplo (kit $54.000, 100 det. nominales, 6 de calibración, 10 de CCI, descartables $450,
repeticiones 2 %, fijos $180.000, CCE $20.000, volumen 300, contingencia 5 %):

| Concepto | Fórmula | Resultado |
|---|---|---|
| Determinaciones útiles | nominales − calibración − CCI (mínimo 1) | 84 |
| Reactivo por determinación | precio kit / útiles × (1 + repeticiones) | $655,71 |
| Costo total | (reactivo + descartables + CCE/volumen + fijos/volumen) × (1 + contingencia) | $1.861,00 |
| Margen % | (arancel − costo) / arancel | sobre el ingreso (no es recargo) |
| Punto de equilibrio | (fijos + CCE) × (1+cont) / (arancel − (reactivo + descartables) × (1+cont)) | resultado 0 en ese punto |
| UB mínimo para margen M | costo / (UB × (1 − débito) × (1 − M)) | margen resultante = M |
| Valor real del ingreso | ingreso / (1 + inflación mensual)^(plazo/30) | descuenta el plazo de cobro |
| Kits por mes | volumen × (1 + repeticiones) / útiles | gasto = volumen × reactivo por det. |

## Observaciones que no se modificaron (decisión tuya)
1. En Previsiones, el % de débito global se aplica sobre el arancel. Si el arancel ya se calculó neto de débito en el
   modo NBU / Obra social, el débito se descuenta dos veces: conviene dejar el débito global en 0 en ese caso.
2. Los aranceles y la estructura fija no se actualizan por inflación en Previsiones (solo los insumos): es una
   hipótesis conservadora.
3. Las repeticiones multiplican el reactivo pero no los descartables.
4. El punto de equilibrio por determinación supone que esa práctica sola cubre toda la estructura; el equilibrio
   global (Tendencias, Resumen) usa el mix real de volúmenes.
