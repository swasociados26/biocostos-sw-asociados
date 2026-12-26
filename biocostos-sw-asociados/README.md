# BioCosteo Lab - S&W Asociados (Mobile App v1.1 con Manual Integrado)

Aplicación móvil para Directores Técnicos y Bioquímicos para costeo analítico por determinación, control de mermas técnicas (calibradores + CCI + CCE), previsiones de tesorería a 1-6 meses y fondo de contingencias.

## Manual Instructivo Básico (Integrado en la App)

### Paso 1: Configurar Estructura General (Pestaña "Contingencias")
- Carga los Costos Fijos mensuales (alquiler, sueldos, servicios, sistema LIS).
- Asigna el gasto mensual del CCE (PEEC, RIQAS) y el volumen global del mes (para prorratear la estructura equitativamente).
- Fija el porcentaje de fondo de reserva para imprevistos (5% a 10%).

### Paso 2: Cargar Determinaciones y Calidad (Pestaña "Catálogo")
- Define el precio del kit y las pruebas nominales del inserto.
- Descuenta los gastos de calibración y sueros control (CCI normal y patológico) para obtener las pruebas útiles reales.
- Agrega el costo de consumibles directos (tips, tubos primarios, agujas, cubetas) y la tasa de merma/repetición (1.5% a 3%).
- Ingresa el arancel acordado con obras sociales, prepagas o pacientes particulares.

### Paso 3: Interpretar el Semáforo de Margen (Pestaña "Resumen")
- **Verde (>25%):** Práctica sólida y rentable.
- **Ámbar (5% a 25%):** Margen ajustado; sensible a subas de reactivos.
- **Rojo (<5% o negativo):** Práctica a pérdida; requiere renegociar convenio o auditar la técnica.
- **Punto de Equilibrio:** Volumen mínimo mensual requerido para absorber costos fijos.

### Paso 4: Previsiones a Corto Plazo y Contingencias (Pestañas "Previsiones" y "Contingencias")
- Modela plazos reales de cobro de obras sociales (30 a 90 días) y débitos de auditoría.
- Simula la inflación mensual en reactivos dolarizados.
- Registra siniestros (rotura de lámpara halógena, pérdida de cadena de frío) en el libro de contingencias.

---

## Paleta Institucional (S&W Asociados)
- **Azul Marino Profundo**: `#0A192F`
- **Azul Corporativo**: `#1E3A8A`
- **Azul Cyan Eléctrico**: `#0284C7`
- **Fondo de lectura**: `#F1F5F9`

## Cómo compilar y generar la App
```bash
flutter pub get

# Para Android (APK instalable):
flutter build apk --release

# Para Android (Google Play Bundle):
flutter build appbundle --release

# Para iPhone (iOS):
cd ios && pod install && cd ..
flutter build ipa --release
```
