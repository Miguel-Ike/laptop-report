# 💻 Laptop-Report (v1.5.2)

**Laptop-Report** es una herramienta profesional, modular y portátil desarrollada en PowerShell (5.1+) para realizar auditorías técnicas completas de equipos portátiles y computadoras de escritorio bajo Windows 10 y Windows 11.

Diseñada para técnicos de soporte, auditores de hardware y usuarios finales, la herramienta se ejecuta directamente desde una **memoria USB en 1 solo clic**, sin necesidad de instalar programas adicionales ni otorgar permisos elevados de administrador.

---

## 🚀 Características Principales

- **Ejecución Portátil 1-Clic**: Incluye un script ejecutable `.bat` preparado para ejecutarse directamente desde memorias USB (FAT32/NTFS/exFAT).
- **Arquitectura Decoplada y Modular**: Módulos independientes por subsistema con manejo estricto de errores (`try/catch`) que retornan objetos nativos de PowerShell.
- **Doble Reporte Automático en TXT (UTF-8 con BOM)**:
  - `report_detallado_<Equipo>_<FechaHora>.txt`: Informe completo y técnico organizado por secciones.
  - `report_resumen_<Equipo>_<FechaHora>.txt`: Resumen ejecutivo directo de 7 líneas para lectura rápida.

---

## 🔍 Subsistemas Auditados

1. **Información del Sistema**:
   - Nombre de equipo, Fabricante, Modelo exacto, Tipo de chasis, Modo BIOS (UEFI/Legacy), Sistema Operativo y Arquitectura (64 bits).

2. **Hardware Principal**:
   - **Procesador (CPU)**: Modelo, núcleos físicos, hilos lógicos, frecuencia base y frecuencia máxima alcanzable.
   - **Memoria RAM**: Capacidad total en GB, slots ocupados/totales, velocidad máxima en MHz, formato (SODIMM/DIMM) y detalle técnico por módulo (banco, capacidad, fabricante, número de parte y velocidad).
   - **Placa Base (Motherboard)**: Fabricante, producto/modelo y número de serie.
   - **Teclado**: Detección de idioma y distribución (Español Latinoamérica, España, Inglés EE.UU., etc.) y presencia de retroiluminación (*Sí*, *No*, *No se detecta*).

3. **Unidades de Almacenamiento Físico**:
   - Filtrado exclusivo para discos físicos (excluye particiones lógicas, unidades USB o virtuales).
   - Modelo del disco, tipo de medio (*SSD NVMe*, *SSD SATA*, *HDD*), capacidad en GB, bus de interfaz, estado de salud y operatividad.

4. **Tarjeta Gráfica y Pantalla Principal**:
   - Modelo de la GPU, memoria VRAM dedicada/compartida.
   - Resolución actual de pantalla (ej. `1920 x 1200`), frecuencia de refresco en Hz y tamaño físico estimado en pulgadas.

5. **Salud de la Batería**:
   - Extracción automatizada desde el informe nativo de Windows (`powercfg /batteryreport`).
   - Estado de conexión, porcentaje de carga actual, **Capacidad de Diseño (mWh)**, **Capacidad Máxima Actual (mWh)**, **Porcentaje de Salud (%)**, **Nivel de Desgaste (%)** y **Ciclos de Carga**.

6. **Red y Conectividad Inalámbrica**:
   - Adaptador Wi-Fi y estándar/protocolo alcanzable (*Wi-Fi 6E*, *Wi-Fi 6*, *Wi-Fi 5*, etc.).
   - Adaptador Bluetooth, estado operativo y fabricante.

7. **Seguridad (Chip TPM)**:
   - Presencia de módulo de plataforma segura (TPM) y versión de especificación (*TPM 2.0* / *TPM 1.2* / *No Presente*).

---

## 🛠️ Guía de Ejecución Paso a Paso

### Opción 1: Ejecución en 1 Clic desde USB (Recomendada)

1. Copia la carpeta `laptop-report` dentro de tu memoria USB.
2. Abre la memoria USB en la computadora que deseas auditar.
3. Haz doble clic sobre el archivo **`Generar-Informe.bat`**.
4. La herramienta analizará el equipo automáticamente en segundos.
5. Al finalizar, los dos informes creados (`report_detallado_...txt` y `report_resumen_...txt`) se guardarán en la carpeta **`Reports\`** y se abrirán automáticamente en el Bloc de Notas.

---

### Opción 2: Ejecución desde Consola PowerShell

1. Abre una ventana de **PowerShell** en el directorio raíz del proyecto.
2. Ejecuta el orquestador principal con el parámetro de omisión de política de ejecución:
   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File .\core\Laptop-Report.ps1
   ```
3. *(Opcional)* Si deseas omitir la apertura automática del Bloc de Notas:
   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File .\core\Laptop-Report.ps1 -ShowReport:$false
   ```

---

## 📄 Formato de Informes Generados

Los informes se guardan automáticamente dentro de la carpeta `Reports\` ubicada en la raíz del proyecto.

### 1. Informe Resumen Ejecutivo (`report_resumen_...txt`)
```text
LENOVO 21HE001GCL 14 pulgadas
13th Gen Intel(R) Core(TM) i7-1355U
16 GB RAM
476.94 GB SSD (NVMe)
1920 x 1200 Resolución
No se detecta  Teclado Retroiluminado  
85.7 %  Salud de Batería
```

### 2. Informe Técnico Detallado (`report_detallado_...txt`)
```text
================================================================================
                     LAPTOP-REPORT - INFORME TÉCNICO DE AUDITORÍA               
================================================================================
Fecha de Generación : 2026-07-26 14:15:43
Equipo Auditado     : THINKPAD-T14
Herramienta         : Laptop-Report (Ejecución Portátil USB)
================================================================================

1. INFORMACIÓN DEL SISTEMA
--------------------------------------------------------------------------------
  Nombre de Equipo         : THINKPAD-T14
  Fabricante               : LENOVO
  Modelo                   : 21HE001GCL
  Tipo de Chasis           : Notebook
  Modo de Arranque         : UEFI
  Sistema Operativo        : Microsoft Windows 11 Pro
  Arquitectura             : 64 bits

2. HARDWARE PRINCIPAL
--------------------------------------------------------------------------------
PROCESADOR (CPU):
  Modelo                   : 13th Gen Intel(R) Core(TM) i7-1355U
  Núcleos Físicos          : 10
  Hilos Lógicos            : 12
  Frecuencia Base          : 1.7 GHz (1700 MHz)
  Frecuencia Máxima        : 2.61 GHz (2611 MHz)

MEMORIA RAM:
  Memoria Total            : 16 GB
  Slots Utilizados         : 1 de 1
  Velocidad Máxima         : 5600 MHz
  Formato                  : SODIMM
  Módulos Instalados:
    - [Controller0-ChannelA] 16 GB | Fab: SK Hynix | Parte: HMCG78AGBSA092N | Vel: 5600 MHz

PLACA BASE:
  Fabricante               : LENOVO
  Producto / Modelo        : 21HE001GCL
  Número de Serie          : L1HF42N02GH

TECLADO:
  Idioma / Distribución    : Español (Latinoamérica)
  Retroiluminado           : No se detecta

... (Secciones 3 a 7)
================================================================================
               FIN DEL INFORME TÉCNICO DE AUDITORÍA - LAPTOP-REPORT             
================================================================================
```

---

## 📁 Arquitectura del Proyecto

```text
laptop-report/
├── Generar-Informe.bat       # Lanzador portátil de 1-clic
├── README.md                 # Manual de usuario y documentación técnica
├── .gitignore                # Reglas de git (ignora la carpeta Reports/)
├── core/
│   ├── Laptop-Report.ps1     # Orquestador principal de la auditoría
│   ├── Report.ps1            # Módulo exclusivo de formateo y exportación TXT
│   └── Modules/
│       ├── SystemInfo.ps1    # Módulo de inspección de Sistema y BIOS
│       ├── HardwareInfo.ps1  # Módulo de CPU, RAM, Placa Base y Teclado
│       ├── StorageInfo.ps1   # Módulo de Almacenamiento Físico
│       ├── GraphicsInfo.ps1  # Módulo de Gráficos y Pantalla Principal
│       ├── BatteryInfo.ps1   # Módulo de Batería y parsing powercfg
│       ├── NetworkInfo.ps1   # Módulo de Conectividad Wi-Fi y Bluetooth
│       └── SecurityInfo.ps1  # Módulo de Chip de Seguridad TPM
└── Reports/                  # Directorio de salida para los informes TXT generados
```

---

## 💻 Requisitos del Sistema

- **Sistema Operativo**: Windows 10 / Windows 11 (32 o 64 bits).
- **Entorno de Ejecución**: PowerShell 5.1 o superior (incluido de forma nativa en Windows 10/11).
- **Compatibilidad de Almacenamiento**: Memorias USB o discos externos formateados en FAT32, NTFS o exFAT.

---

## 📜 Licencia

Desarrollado bajo licencia **MIT**. Libre para uso comercial, técnico y personal.
