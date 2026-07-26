<#
.SYNOPSIS
    Modulo exclusivo para la generacion, formateo y escritura del informe tecnico (Detallado y Resumen) en archivo TXT.
.DESCRIPTION
    Laptop-Report - Generador de Informes TXT.
    Este archivo es el UNICO componente autorizado en el proyecto para construir la representacion
    de texto e interactuar con el sistema de archivos para guardar el informe detallado (report_detallado_...)
    y el resumen ejecutivo (report_resumen_...).
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Export-LaptopReportTxt {
    <#
    .SYNOPSIS
        Genera y guarda los archivos de informe tecnico (Detallado y Resumen) en formato TXT.
    .DESCRIPTION
        Recibe el objeto consolidado con los datos de auditoria de todos los modulos,
        construye el informe detallado y el resumen ejecutivo formateado, y guarda ambos en disco.
    .PARAMETER AuditData
        [PSCustomObject] Objeto maestro con la informacion de todos los subsistemas.
    .PARAMETER OutputPath
        [string] Ruta personalizada para guardar el archivo detallado .txt. Si se omite, se guarda en Reports\.
    .OUTPUTS
        [PSCustomObject] Objeto con los resultados de guardado de los informes.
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
        # 1. Determinar rutas de salida por defecto en la carpeta 'Reports' de la raíz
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
            $fileName = "report_detallado_${cleanCompName}_${timeStamp}.txt"
            $summaryFileName = "report_resumen_${cleanCompName}_${timeStamp}.txt"
            $OutputPath = Join-Path -Path $reportsFolder -ChildPath $fileName
            $SummaryPath = Join-Path -Path $reportsFolder -ChildPath $summaryFileName
        } else {
            $parentDir = Split-Path -Path $OutputPath -Parent
            if (-not [string]::IsNullOrWhiteSpace($parentDir) -and -not (Test-Path -Path $parentDir)) {
                $null = New-Item -Path $parentDir -ItemType Directory -Force -ErrorAction Stop
            }
            $baseNameWithoutExt = [System.IO.Path]::GetFileNameWithoutExtension($OutputPath)
            $ext = [System.IO.Path]::GetExtension($OutputPath)
            $SummaryPath = Join-Path -Path $parentDir -ChildPath ("report_resumen_${baseNameWithoutExt}${ext}")
        }

        # Helper para formatear claves y valores alineados
        function Format-KeyValue ([string]$key, [string]$value, [int]$padWidth = 25) {
            return "  " + $key.PadRight($padWidth) + ": " + $value
        }

        # Caracteres unicode con acentos ortograficos (ASCII Safe)
        $aAcc = [char]0x00E1  # á
        $eAcc = [char]0x00E9  # é
        $iAcc = [char]0x00ED  # í
        $oAcc = [char]0x00F3  # ó
        $uAcc = [char]0x00FA  # ú
        $nTilde = [char]0x00F1 # ñ
        $AAccCaps = [char]0x00C1 # Á
        $EAccCaps = [char]0x00C9 # É
        $IAccCaps = [char]0x00CD # Í
        $OAccCaps = [char]0x00D3 # Ó
        $UAccCaps = [char]0x00DA # Ú

        $lines = [System.Collections.Generic.List[string]]::new()

        # Encabezado Principal
        $lines.Add("================================================================================")
        $lines.Add("                     LAPTOP-REPORT - INFORME T${EAccCaps}CNICO DE AUDITOR${IAccCaps}A               ")
        $lines.Add("================================================================================")
        $lines.Add("Fecha de Generaci${oAcc}n : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
        $lines.Add("Equipo Auditado     : $($AuditData.Sistema.NombreEquipo)")
        $lines.Add("Herramienta         : Laptop-Report (Ejecuci${oAcc}n Port${aAcc}til USB)")
        $lines.Add("================================================================================")
        $lines.Add("")

        # ----------------------------------------------------------------------
        # 1. INFORMACIÓN DEL SISTEMA
        # ----------------------------------------------------------------------
        $sys = $AuditData.Sistema
        $lines.Add("1. INFORMACI${OAccCaps}N DEL SISTEMA")
        $lines.Add("--------------------------------------------------------------------------------")
        $lines.Add((Format-KeyValue "Nombre de Equipo" $sys.NombreEquipo))
        $lines.Add((Format-KeyValue "Fabricante" $sys.Fabricante))
        $lines.Add((Format-KeyValue "Modelo" $sys.Modelo))
        $lines.Add((Format-KeyValue "Tipo de Chasis" $sys.TipoChasis))
        $lines.Add((Format-KeyValue "Modo de Arranque" $sys.ModoBIOS))
        $lines.Add((Format-KeyValue "Sistema Operativo" $sys.SistemaOperativo))
        $lines.Add((Format-KeyValue "Arquitectura" $sys.Arquitectura))
        $lines.Add("")

        # ----------------------------------------------------------------------
        # 2. HARDWARE PRINCIPAL (CPU, RAM, PLACA BASE, TECLADO)
        # ----------------------------------------------------------------------
        $hw = $AuditData.Hardware
        $lines.Add("2. HARDWARE PRINCIPAL")
        $lines.Add("--------------------------------------------------------------------------------")
        
        # CPU
        $cpu = $hw.Procesador
        $lines.Add("PROCESADOR (CPU):")
        $lines.Add((Format-KeyValue "Modelo" $cpu.Modelo))
        $lines.Add((Format-KeyValue "N${uAcc}cleos F${iAcc}sicos" "$($cpu.NucleosFisicos)"))
        $lines.Add((Format-KeyValue "Hilos L${oAcc}gicos" "$($cpu.HilosLogicos)"))
        $lines.Add((Format-KeyValue "Frecuencia Base" $cpu.FrecuenciaBase))
        $lines.Add((Format-KeyValue "Frecuencia M${aAcc}xima" $cpu.FrecuenciaMaxima))
        $lines.Add("")

        # RAM
        $ram = $hw.MemoriaRAM
        $lines.Add("MEMORIA RAM:")
        $lines.Add((Format-KeyValue "Memoria Total" "$($ram.MemoriaTotalGB) GB"))
        $lines.Add((Format-KeyValue "Slots Utilizados" "$($ram.SlotsOcupados) de $($ram.SlotsTotales)"))
        $lines.Add((Format-KeyValue "Velocidad M${aAcc}xima" $ram.VelocidadMHz))
        $lines.Add((Format-KeyValue "Formato" $ram.FormFactor))
        if ($ram.Modulos -and $ram.Modulos.Count -gt 0) {
            $lines.Add("  M${oAcc}dulos Instalados:")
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
        $lines.Add((Format-KeyValue "N${uAcc}mero de Serie" $board.NumeroSerie))
        $lines.Add("")

        # Teclado
        $kbd = $hw.Teclado
        if ($kbd) {
            $lines.Add("TECLADO:")
            $lines.Add((Format-KeyValue "Idioma / Distribuci${oAcc}n" $kbd.IdiomaDistribucion))
            $lines.Add((Format-KeyValue "Retroiluminado" $kbd.Retroiluminado))
            $lines.Add("")
        }

        # ----------------------------------------------------------------------
        # 3. UNIDADES DE ALMACENAMIENTO FÍSICO
        # ----------------------------------------------------------------------
        $st = $AuditData.Almacenamiento
        $lines.Add("3. UNIDADES DE ALMACENAMIENTO F${IAccCaps}SICO (DISCOS)")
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
            $lines.Add("  No se detectaron unidades de disco f${iAcc}sico.")
            $lines.Add("")
        }

        # ----------------------------------------------------------------------
        # 4. TARJETA GRÁFICA Y PANTALLA PRINCIPAL
        # ----------------------------------------------------------------------
        $gfx = $AuditData.Graficos
        $lines.Add("4. TARJETA GR${AAccCaps}FICA Y PANTALLA PRINCIPAL")
        $lines.Add("--------------------------------------------------------------------------------")
        
        $gpu = $gfx.TarjetaGrafica
        $lines.Add("TARJETA GR${AAccCaps}FICA:")
        $lines.Add((Format-KeyValue "Modelo" $gpu.Nombre))
        $lines.Add((Format-KeyValue "Memoria VRAM" $gpu.VRAM))
        $lines.Add("")

        $screen = $gfx.PantallaPrincipal
        $lines.Add("PANTALLA PRINCIPAL:")
        $lines.Add((Format-KeyValue "Resoluci${oAcc}n Actual" $screen.ResolucionActual))
        $lines.Add((Format-KeyValue "Frecuencia" $screen.Frecuencia))
        $lines.Add((Format-KeyValue "Tama${nTilde}o F${iAcc}sico" $screen.TamanoPulgadas))
        $lines.Add("")

        # ----------------------------------------------------------------------
        # 5. SALUD DE LA BATERÍA
        # ----------------------------------------------------------------------
        $bat = $AuditData.Bateria
        $lines.Add("5. SALUD DE LA BATER${IAccCaps}A")
        $lines.Add("--------------------------------------------------------------------------------")
        if ($bat.TieneBateria) {
            $lines.Add((Format-KeyValue "Estado de Conexi${oAcc}n" $bat.EstadoConexion))
            $lines.Add((Format-KeyValue "Porcentaje de Carga" $bat.PorcentajeCarga))
            $lines.Add((Format-KeyValue "Capacidad de Dise${nTilde}o" $bat.CapacidadDisenomWh))
            $lines.Add((Format-KeyValue "Capacidad Actual (M${aAcc}x)" $bat.CapacidadActualmWh))
            $lines.Add((Format-KeyValue "Porcentaje de Salud" $bat.PorcentajeSalud))
            $lines.Add((Format-KeyValue "Nivel de Desgaste" $bat.NivelDesgaste))
            $lines.Add((Format-KeyValue "Ciclos de Carga" "$($bat.CiclosCarga)"))
        } else {
            $lines.Add((Format-KeyValue "Estado de Bater${iAcc}a" $bat.EstadoConexion))
            $lines.Add((Format-KeyValue "Detalle" $bat.MensajeError))
        }
        $lines.Add("")

        # ----------------------------------------------------------------------
        # 6. RED Y CONECTIVIDAD INALÁMBRICA (WI-FI Y BLUETOOTH)
        # ----------------------------------------------------------------------
        $net = $AuditData.Red
        $lines.Add("6. RED Y CONECTIVIDAD INAL${AAccCaps}MBRICA")
        $lines.Add("--------------------------------------------------------------------------------")
        
        $wifi = $net.WiFi
        $lines.Add("CONEXI${OAccCaps}N WI-FI:")
        if ($wifi.Presente) {
            $lines.Add((Format-KeyValue "Adaptador Wi-Fi" $wifi.NombreAdaptador))
            $lines.Add((Format-KeyValue "Est${aAcc}ndar / Protocolo" $wifi.TipoWiFi))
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
        # 7. SEGURIDAD (MÓDULO TPM)
        # ----------------------------------------------------------------------
        $sec = $AuditData.Seguridad
        $lines.Add("7. SEGURIDAD (M${OAccCaps}DULO TPM)")
        $lines.Add("--------------------------------------------------------------------------------")
        $tpmPresStr = if ($sec.TPMPresente) { "S${iAcc}" } else { "No" }

        $lines.Add((Format-KeyValue "M${oAcc}dulo TPM Presente" $tpmPresStr))
        $lines.Add((Format-KeyValue "Versi${oAcc}n de TPM" $sec.VersionTPM))
        $lines.Add("")

        # Pie de Informe
        $lines.Add("================================================================================")
        $lines.Add("               FIN DEL INFORME T${EAccCaps}CNICO DE AUDITOR${IAccCaps}A - LAPTOP-REPORT             ")
        $lines.Add("================================================================================")

        # Escribir informe detallado a disco en UTF-8 con BOM
        $utf8WithBom = New-Object System.Text.UTF8Encoding($true)
        [System.IO.File]::WriteAllLines($OutputPath, $lines, $utf8WithBom)
        $fileInfo = Get-Item -Path $OutputPath

        # ----------------------------------------------------------------------
        # GENERAR INFORME RESUMEN (report_resumen_...)
        # ----------------------------------------------------------------------
        $summaryLines = [System.Collections.Generic.List[string]]::new()

        # Construir almacenamiento resumido (e.g. 476.94 GB SSD (NVMe))
        $storageStr = "N/A"
        if ($st.DiscosFisicos -and $st.DiscosFisicos.Count -gt 0) {
            $diskSummaryList = @()
            foreach ($d in $st.DiscosFisicos) {
                $typeLabel = $d.TipoMedia
                if ($d.BusType -and $d.BusType -ne "N/A" -and $d.TipoMedia -notmatch [regex]::Escape($d.BusType)) {
                    $typeLabel = "$($d.TipoMedia) ($($d.BusType))"
                }
                $diskSummaryList += "$($d.CapacidadGB) GB $typeLabel"
            }
            $storageStr = $diskSummaryList -join " | "
        }

        # 1. Fabricante Modelo Tamaño Físico
        $summaryLines.Add("$($sys.Fabricante) $($sys.Modelo) $($screen.TamanoPulgadas)")

        # 2. Modelo Procesador
        $summaryLines.Add($cpu.Modelo)

        # 3. X GB RAM
        $summaryLines.Add("$($ram.MemoriaTotalGB) GB RAM")

        # 4. X GB SSD (NVMe)
        $summaryLines.Add($storageStr)

        # 5. M x N Resolución
        $summaryLines.Add("$($screen.ResolucionActual) Resoluci${oAcc}n")

        # 6. Teclado Retroiluminado
        $summaryLines.Add("$($kbd.Retroiluminado)  Teclado Retroiluminado  ")

        # 7. Porcentaje de Salud de Batería
        $summaryLines.Add("$($bat.PorcentajeSalud)  Salud de Bater${iAcc}a")

        # Escribir informe resumen a disco en UTF-8 con BOM
        [System.IO.File]::WriteAllLines($SummaryPath, $summaryLines, $utf8WithBom)
        $summaryFileInfo = Get-Item -Path $SummaryPath

        return [PSCustomObject]@{
            Exito                = $true
            RutaArchivo          = $OutputPath
            NombreArchivo        = $fileInfo.Name
            RutaResumen          = $SummaryPath
            NombreArchivoResumen = $summaryFileInfo.Name
            TamanoBytes          = $fileInfo.Length
            TotalLineas          = $lines.Count
            FechaCreacion        = $fileInfo.CreationTime
            Estado               = "OK"
            MensajeError         = $null
        }
    } catch {
        return [PSCustomObject]@{
            Exito                = $false
            RutaArchivo          = $OutputPath
            NombreArchivo        = "N/A"
            RutaResumen          = "N/A"
            NombreArchivoResumen = "N/A"
            TamanoBytes          = 0
            TotalLineas          = 0
            FechaCreacion        = $null
            Estado               = "ERROR"
            MensajeError         = $_.Exception.Message
        }
    }
}