<#
.SYNOPSIS
    Modulo exclusivo para la generacion, formateo y escritura del informe tecnico en archivo TXT.
.DESCRIPTION
    Laptop-Report v1.0 - Generador de Informe TXT.
    Este archivo es el UNICO componente autorizado en el proyecto para construir la representacion
    de texto e interactuar con el sistema de archivos para guardar el informe tecnico final.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Export-LaptopReportTxt {
    <#
    .SYNOPSIS
        Genera y guarda el archivo de informe tecnico en formato TXT.
    .DESCRIPTION
        Recibe el objeto consolidado con los datos de auditoria de todos los modulos,
        construye las secciones formateadas con lineas divisorias y guarda el resultado en disco.
    .PARAMETER AuditData
        [PSCustomObject] Objeto maestro con la informacion de todos los subsistemas.
    .PARAMETER OutputPath
        [string] Ruta personalizada para guardar el archivo .txt. Si se omite, se guarda en Reports\.
    .OUTPUTS
        [PSCustomObject] Objeto con el resultado del guardado del archivo.
    .EXAMPLE
        Export-LaptopReportTxt -AuditData $AuditData -OutputPath "C:\Reportes\Laptop.txt"
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [PSCustomObject]$AuditData,

        [Parameter(Mandatory = $false)]
        [string]$OutputPath
    )

    try {
        # 1. Determinar ruta de salida por defecto en la carpeta 'Reports' de la raíz
        if ([string]::IsNullOrWhiteSpace($OutputPath)) {
            $rootDir = Split-Path -Path $PSScriptRoot -Parent
            if (-not (Test-Path -Path (Join-Path -Path $rootDir -ChildPath "core"))) {
                $rootDir = $PSScriptRoot
            }
            
            $reportsFolder = Join-Path -Path $rootDir -ChildPath "Reports"
            if (-not (Test-Path -Path $reportsFolder)) {
                $null = New-Item -Path $reportsFolder -ItemType Directory -Force -ErrorAction Stop
            }
            $cleanCompName = ($AuditData.Sistema.NombreEquipo -replace '[\\/:*?"<>|]', '_').Trim()
            $timeStamp = (Get-Date).ToString("yyyyMMdd_HHmmss")
            $fileName = "Report_${cleanCompName}_${timeStamp}.txt"
            $OutputPath = Join-Path -Path $reportsFolder -ChildPath $fileName
        } else {
            # Asegurar que el directorio contenedor exista
            $parentDir = Split-Path -Path $OutputPath -Parent
            if (-not [string]::IsNullOrWhiteSpace($parentDir) -and -not (Test-Path -Path $parentDir)) {
                $null = New-Item -Path $parentDir -ItemType Directory -Force -ErrorAction Stop
            }
        }

        # Helper para formatear claves y valores alineados
        function Format-KeyValue ([string]$key, [string]$value, [int]$padWidth = 25) {
            return "  " + $key.PadRight($padWidth) + ": " + $value
        }

        $lines = [System.Collections.Generic.List[string]]::new()

        # Encabezado Principal
        $lines.Add("================================================================================")
        $lines.Add("                     LAPTOP-REPORT v1.0 - INFORME TECNICO DE AUDITORIA          ")
        $lines.Add("================================================================================")
        $lines.Add("Fecha de Generacion : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
        $lines.Add("Equipo Auditado     : $($AuditData.Sistema.NombreEquipo)")
        $lines.Add("Herramienta         : Laptop-Report v1.0 (Ejecucion Portatil USB)")
        $lines.Add("================================================================================")
        $lines.Add("")

        # ----------------------------------------------------------------------
        # 1. INFORMACION DEL SISTEMA
        # ----------------------------------------------------------------------
        $sys = $AuditData.Sistema
        $lines.Add("1. INFORMACION DEL SISTEMA")
        $lines.Add("--------------------------------------------------------------------------------")
        $lines.Add((Format-KeyValue "Nombre de Equipo" $sys.NombreEquipo))
        $lines.Add((Format-KeyValue "Fabricante" $sys.Fabricante))
        $lines.Add((Format-KeyValue "Modelo" $sys.Modelo))
        $lines.Add((Format-KeyValue "Numero de Serie" $sys.NumeroSerie))
        $lines.Add((Format-KeyValue "UUID del Sistema" $sys.UUID))
        $lines.Add((Format-KeyValue "Tipo de Chasis" $sys.TipoChasis))
        $lines.Add((Format-KeyValue "Version de BIOS" "$($sys.VersionBIOS) (Fecha: $($sys.FechaBIOS))"))
        $lines.Add((Format-KeyValue "Modo de Arranque" $sys.ModoBIOS))
        $lines.Add((Format-KeyValue "Sistema Operativo" $sys.SistemaOperativo))
        $lines.Add((Format-KeyValue "Arquitectura" $sys.Arquitectura))
        $lines.Add((Format-KeyValue "Version de SO" $sys.VersionOS))
        $lines.Add((Format-KeyValue "Fecha de Instalacion" $sys.FechaInstalacion))
        $lines.Add((Format-KeyValue "Tiempo de Actividad" $sys.TiempoActividad))
        $lines.Add("")

        # ----------------------------------------------------------------------
        # 2. HARDWARE PRINCIPAL (CPU, RAM, PLACA BASE)
        # ----------------------------------------------------------------------
        $hw = $AuditData.Hardware
        $lines.Add("2. HARDWARE PRINCIPAL")
        $lines.Add("--------------------------------------------------------------------------------")
        
        # CPU
        $cpu = $hw.Procesador
        $lines.Add("PROCESADOR (CPU):")
        $lines.Add((Format-KeyValue "Modelo" $cpu.Modelo))
        $lines.Add((Format-KeyValue "Fabricante" $cpu.Fabricante))
        $lines.Add((Format-KeyValue "Nucleos Fisicos" "$($cpu.NucleosFisicos)"))
        $lines.Add((Format-KeyValue "Hilos Logicos" "$($cpu.HilosLogicos)"))
        $lines.Add((Format-KeyValue "Frecuencia Base" $cpu.FrecuenciaBase))
        $lines.Add("")

        # RAM
        $ram = $hw.MemoriaRAM
        $lines.Add("MEMORIA RAM:")
        $lines.Add((Format-KeyValue "Memoria Total" "$($ram.MemoriaTotalGB) GB"))
        $lines.Add((Format-KeyValue "Slots Utilizados" "$($ram.SlotsOcupados) de $($ram.SlotsTotales)"))
        $lines.Add((Format-KeyValue "Velocidad Maxima" $ram.VelocidadMHz))
        $lines.Add((Format-KeyValue "Formato Predominante" $ram.FormFactor))
        if ($ram.Modulos -and $ram.Modulos.Count -gt 0) {
            $lines.Add("  Modulos Instalados:")
            foreach ($mod in $ram.Modulos) {
                $lines.Add("    - [$($mod.Ubicacion)] $($mod.CapacidadGB) GB | Fab: $($mod.Fabricante) | Parte: $($mod.NumeroParte) | Vel: $($mod.Velocidad)")
            }
        }
        $lines.Add("")

        # Placa Base
        $board = $hw.PlacaBase
        $lines.Add("PLACA BASE:")
        $lines.Add((Format-KeyValue "Fabricante" $board.Fabricante))
        $lines.Add((Format-KeyValue "Producto / Modelo" $board.Producto))
        $lines.Add((Format-KeyValue "Numero de Serie" $board.NumeroSerie))
        $lines.Add("")

        # ----------------------------------------------------------------------
        # 3. UNIDADES DE ALMACENAMIENTO FISICO
        # ----------------------------------------------------------------------
        $st = $AuditData.Almacenamiento
        $lines.Add("3. UNIDADES DE ALMACENAMIENTO FISICO (DISCOS)")
        $lines.Add("--------------------------------------------------------------------------------")
        $lines.Add((Format-KeyValue "Total Discos Detectados" "$($st.TotalDiscos)"))
        $lines.Add("")

        if ($st.DiscosFisicos -and $st.DiscosFisicos.Count -gt 0) {
            foreach ($disk in $st.DiscosFisicos) {
                $lines.Add("  [Disco #$($disk.NumeroDisco)]")
                $lines.Add("    " + "Modelo".PadRight(23) + ": $($disk.Modelo)")
                $lines.Add("    " + "Tipo de Medio".PadRight(23) + ": $($disk.TipoMedia)")
                $lines.Add("    " + "Capacidad".PadRight(23) + ": $($disk.CapacidadGB) GB")
                $lines.Add("    " + "Tipo de Bus".PadRight(23) + ": $($disk.BusType)")
                $lines.Add("    " + "Estado de Salud".PadRight(23) + ": $($disk.EstadoSalud)")
                $lines.Add("    " + "Estado Operativo".PadRight(23) + ": $($disk.EstadoOp)")
                $lines.Add("")
            }
        } else {
            $lines.Add("  No se detectaron unidades de disco fisico.")
            $lines.Add("")
        }

        # ----------------------------------------------------------------------
        # 4. TARJETA GRAFICA Y PANTALLA PRINCIPAL
        # ----------------------------------------------------------------------
        $gfx = $AuditData.Graficos
        $lines.Add("4. TARJETA GRAFICA Y PANTALLA PRINCIPAL")
        $lines.Add("--------------------------------------------------------------------------------")
        
        $gpu = $gfx.TarjetaGrafica
        $lines.Add("TARJETA GRAFICA:")
        $lines.Add((Format-KeyValue "Modelo" $gpu.Nombre))
        $lines.Add((Format-KeyValue "Memoria VRAM" $gpu.VRAM))
        $lines.Add((Format-KeyValue "Version de Driver" "$($gpu.VersionControlador) (Fecha: $($gpu.FechaControlador))"))
        $lines.Add("")

        $screen = $gfx.PantallaPrincipal
        $lines.Add("PANTALLA PRINCIPAL:")
        $lines.Add((Format-KeyValue "Resolucion Actual" $screen.ResolucionActual))
        $lines.Add((Format-KeyValue "Tamano Fisico" $screen.TamanoPulgadas))
        $lines.Add("")

        # ----------------------------------------------------------------------
        # 5. SALUD DE LA BATERIA
        # ----------------------------------------------------------------------
        $bat = $AuditData.Bateria
        $lines.Add("5. SALUD DE LA BATERIA")
        $lines.Add("--------------------------------------------------------------------------------")
        if ($bat.TieneBateria) {
            $lines.Add((Format-KeyValue "Estado de Conexion" $bat.EstadoConexion))
            $lines.Add((Format-KeyValue "Porcentaje de Carga" $bat.PorcentajeCarga))
            $lines.Add((Format-KeyValue "Capacidad de Diseno" $bat.CapacidadDisenomWh))
            $lines.Add((Format-KeyValue "Capacidad Actual (Max)" $bat.CapacidadActualmWh))
            $lines.Add((Format-KeyValue "Porcentaje de Salud" $bat.PorcentajeSalud))
            $lines.Add((Format-KeyValue "Nivel de Desgaste" $bat.NivelDesgaste))
            $lines.Add((Format-KeyValue "Ciclos de Carga" "$($bat.CiclosCarga)"))
        } else {
            $lines.Add((Format-KeyValue "Estado de Bateria" $bat.EstadoConexion))
            $lines.Add((Format-KeyValue "Detalle" $bat.MensajeError))
        }
        $lines.Add("")

        # ----------------------------------------------------------------------
        # 6. RED Y CONECTIVIDAD INALAMBRICA (WI-FI Y BLUETOOTH)
        # ----------------------------------------------------------------------
        $net = $AuditData.Red
        $lines.Add("6. RED Y CONECTIVIDAD INALAMBRICA")
        $lines.Add("--------------------------------------------------------------------------------")
        
        $wifi = $net.WiFi
        $lines.Add("CONEXION WI-FI:")
        if ($wifi.Presente) {
            $lines.Add((Format-KeyValue "Adaptador Wi-Fi" $wifi.NombreAdaptador))
            $lines.Add((Format-KeyValue "Estandar / Protocolo" $wifi.TipoWiFi))
            $lines.Add((Format-KeyValue "Direccion MAC" $wifi.DireccionMAC))
            $lines.Add((Format-KeyValue "Estado de Conexion" $wifi.EstadoConexion))
            $lines.Add((Format-KeyValue "Direccion IP IPv4" $wifi.DireccionIP))
        } else {
            $lines.Add((Format-KeyValue "Estado Wi-Fi" "No detectado / No disponible"))
        }
        $lines.Add("")

        $bt = $net.Bluetooth
        $lines.Add("BLUETOOTH:")
        if ($bt.Presente) {
            $lines.Add((Format-KeyValue "Adaptador Bluetooth" $bt.NombreDispositivo))
            $lines.Add((Format-KeyValue "Estado" $bt.Estado))
            $lines.Add((Format-KeyValue "Fabricante" $bt.Fabricante))
        } else {
            $lines.Add((Format-KeyValue "Estado Bluetooth" "No detectado / No disponible"))
        }
        $lines.Add("")

        # ----------------------------------------------------------------------
        # 7. SEGURIDAD (TPM)
        # ----------------------------------------------------------------------
        $sec = $AuditData.Seguridad
        $lines.Add("7. SEGURIDAD (MODULO TPM)")
        $lines.Add("--------------------------------------------------------------------------------")
        $tpmPresStr = if ($sec.TPMPresente) { "Si" } else { "No" }
        $tpmHabStr  = if ($sec.Habilitado) { "Si" } else { "No" }
        $tpmActStr  = if ($sec.Activado) { "Si" } else { "No" }
        $tpmRdyStr  = if ($sec.ListoParaUso) { "Listo para uso" } else { "No listo / Deshabilitado" }

        $lines.Add((Format-KeyValue "Modulo TPM Presente" $tpmPresStr))
        $lines.Add((Format-KeyValue "Version de TPM" $sec.VersionTPM))
        $lines.Add((Format-KeyValue "Especificacion Exacta" $sec.VersionEspecifica))
        $lines.Add((Format-KeyValue "Chip Habilitado" $tpmHabStr))
        $lines.Add((Format-KeyValue "Chip Activado" $tpmActStr))
        $lines.Add((Format-KeyValue "Estado de Preparacion" $tpmRdyStr))
        $lines.Add((Format-KeyValue "Version del Fabricante" $sec.VersionFabricante))
        $lines.Add("")

        # Pie de Informe
        $lines.Add("================================================================================")
        $lines.Add("               FIN DEL INFORME TECNICO DE AUDITORIA - LAPTOP-REPORT v1.0         ")
        $lines.Add("================================================================================")

        # Escribir a disco en codificación UTF-8 con BOM para compatibilidad limpia en Notepad
        $utf8WithBom = New-Object System.Text.UTF8Encoding($true)
        [System.IO.File]::WriteAllLines($OutputPath, $lines, $utf8WithBom)

        $fileInfo = Get-Item -Path $OutputPath
        return [PSCustomObject]@{
            Exito          = $true
            RutaArchivo    = $OutputPath
            NombreArchivo  = $fileInfo.Name
            TamanoBytes    = $fileInfo.Length
            TotalLineas    = $lines.Count
            FechaCreacion  = $fileInfo.CreationTime
            Estado         = "OK"
            MensajeError   = $null
        }
    } catch {
        return [PSCustomObject]@{
            Exito          = $false
            RutaArchivo    = $OutputPath
            NombreArchivo  = "N/A"
            TamanoBytes    = 0
            TotalLineas    = 0
            FechaCreacion  = $null
            Estado         = "ERROR"
            MensajeError   = $_.Exception.Message
        }
    }
}
