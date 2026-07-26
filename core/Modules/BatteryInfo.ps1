<#
.SYNOPSIS
    Modulo para recopilar la salud, estado y metricas de la bateria de laptops.
.DESCRIPTION
    Laptop-Report - Modulo de Bateria.
    Genera un informe temporal con powercfg /batteryreport y realiza parsing del HTML para extraer
    capacidad de diseno (mWh), capacidad maxima actual (mWh), porcentaje de salud (%), nivel de
    desgaste (%) y ciclos de carga reales de forma automatizada.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopBatteryInfo {
    <#
    .SYNOPSIS
        Obtiene informacion completa de salud y estado de la bateria de la laptop.
    .DESCRIPTION
        Genera el informe HTML de powercfg /batteryreport para obtener las capacidades reales y ciclos,
        con fallback a WMI root\wmi (BatteryFullChargedCapacity, BatteryStaticData).
    .OUTPUTS
        [PSCustomObject] Objeto con las metricas de la bateria.
    .EXAMPLE
        $Battery = Get-LaptopBatteryInfo
    #>
    [CmdletBinding()]
    param()

    try {
        $win32Bat = Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue

        if (-not $win32Bat) {
            return [PSCustomObject]@{
                TieneBateria          = $false
                EstadoConexion        = "Sin Bateria / PC Escritorio"
                PorcentajeCarga       = "N/A"
                CapacidadDisenomWh    = "N/A"
                CapacidadActualmWh    = "N/A"
                PorcentajeSalud       = "N/A"
                NivelDesgaste         = "N/A"
                CiclosCarga           = "N/A"
                EstadoLectura         = "OK"
                MensajeError          = "No se detecto bateria en este sistema."
            }
        }

        $primaryBat = @($win32Bat)[0]

        # Estado de la bateria (Cargando, Desconectado, Conectado)
        $statusMap = @{
            1 = "Descargando"; 2 = "Conectado a CA (Cargando)"; 3 = "Carga Completa (Conectado a CA)";
            4 = "Carga Baja"; 5 = "Carga Critica"; 6 = "Cargando"; 7 = "Cargando y Alta";
            8 = "Cargando y Baja"; 9 = "Cargando y Critica"; 10 = "Indefinido"; 11 = "Parcialmente Cargado"
        }
        $batteryStatusStr = if ($primaryBat.BatteryStatus -and $statusMap.ContainsKey([int]$primaryBat.BatteryStatus)) {
            $statusMap[[int]$primaryBat.BatteryStatus]
        } else { "Conectado / En Uso" }

        $chargePct = if ($primaryBat.EstimatedChargeRemaining -ne $null) { "$($primaryBat.EstimatedChargeRemaining)%" } else { "N/A" }

        # Metricas a recopilar
        $designCapMWh = 0
        $fullCapMWh = 0
        $cycleCount = "N/A"

        # 1. Metodo Primario: Generar powercfg /batteryreport para obtener Design Capacity, Full Charge Capacity y Cycle Count
        $tempReportPath = Join-Path -Path $env:TEMP -ChildPath "laptop_battery_report.html"
        try {
            $proc = Start-Process -FilePath "powercfg.exe" -ArgumentList "/batteryreport", "/output", "`"$tempReportPath`"" -WindowStyle Hidden -Wait -PassThru -ErrorAction SilentlyContinue
            if (Test-Path -Path $tempReportPath) {
                $html = Get-Content -Path $tempReportPath -Raw -ErrorAction SilentlyContinue
                
                # Extraer DESIGN CAPACITY
                if ($html -match 'DESIGN CAPACITY[\s\S]*?(\d[\d\s,\.]*)\s*mWh') {
                    $rawDesign = $Matches[1] -replace '[^\d]', ''
                    if ($rawDesign) { $designCapMWh = [int64]$rawDesign }
                }

                # Extraer FULL CHARGE CAPACITY
                if ($html -match 'FULL CHARGE CAPACITY[\s\S]*?(\d[\d\s,\.]*)\s*mWh') {
                    $rawFull = $Matches[1] -replace '[^\d]', ''
                    if ($rawFull) { $fullCapMWh = [int64]$rawFull }
                }

                # Extraer CYCLE COUNT
                if ($html -match 'CYCLE COUNT[\s\S]*?(\d+)') {
                    $cycleCount = [int]$Matches[1]
                }

                # Limpieza de archivo temporal
                Remove-Item -Path $tempReportPath -Force -ErrorAction SilentlyContinue
            }
        } catch {}

        # 2. Metodo Secundario: WMI root\wmi fallback si powercfg no reporto designCapMWh o fullCapMWh
        if ($designCapMWh -eq 0 -or $fullCapMWh -eq 0) {
            try {
                if ($fullCapMWh -eq 0) {
                    $fullCapObj = Get-CimInstance -Namespace "root\wmi" -ClassName "BatteryFullChargedCapacity" -ErrorAction SilentlyContinue
                    if ($fullCapObj -and $fullCapObj.FullChargedCapacity) {
                        $fullCapMWh = [int]$fullCapObj.FullChargedCapacity
                    }
                }

                if ($designCapMWh -eq 0) {
                    $staticDataObj = Get-CimInstance -Namespace "root\wmi" -ClassName "BatteryStaticData" -ErrorAction SilentlyContinue
                    if ($staticDataObj) {
                        $firstStatic = @($staticDataObj)[0]
                        if ($firstStatic.DesignedCapacity) {
                            $designCapMWh = [int]$firstStatic.DesignedCapacity
                        }
                    }
                }

                if ($cycleCount -eq "N/A") {
                    $cycleObj = Get-CimInstance -Namespace "root\wmi" -ClassName "BatteryCycleCount" -ErrorAction SilentlyContinue
                    if ($cycleObj -and $cycleObj.CycleCount) {
                        $cycleCount = [int]$cycleObj.CycleCount
                    }
                }
            } catch {}
        }

        # 3. Calcular Porcentaje de Salud y Nivel de Desgaste
        $healthPctStr = "N/A"
        $wearLevelStr = "N/A"

        if ($designCapMWh -gt 0 -and $fullCapMWh -gt 0) {
            $healthRatio = ($fullCapMWh / $designCapMWh) * 100
            if ($healthRatio -gt 100) { $healthRatio = 100.0 }
            
            $healthPct = [math]::Round($healthRatio, 1)
            $wearLevel = [math]::Round(100.0 - $healthPct, 1)

            $healthPctStr = "$healthPct %"
            $wearLevelStr = "$wearLevel %"
        }

        return [PSCustomObject]@{
            TieneBateria          = $true
            EstadoConexion        = $batteryStatusStr
            PorcentajeCarga       = $chargePct
            CapacidadDisenomWh    = if ($designCapMWh -gt 0) { "$designCapMWh mWh" } else { "N/A" }
            CapacidadActualmWh    = if ($fullCapMWh -gt 0) { "$fullCapMWh mWh" } else { "N/A" }
            PorcentajeSalud       = $healthPctStr
            NivelDesgaste         = $wearLevelStr
            CiclosCarga           = $cycleCount
            EstadoLectura         = "OK"
            MensajeError          = $null
        }
    } catch {
        return [PSCustomObject]@{
            TieneBateria          = $false
            EstadoConexion        = "Error al consultar"
            PorcentajeCarga       = "N/A"
            CapacidadDisenomWh    = "N/A"
            CapacidadActualmWh    = "N/A"
            PorcentajeSalud       = "N/A"
            NivelDesgaste         = "N/A"
            CiclosCarga           = "N/A"
            EstadoLectura         = "ERROR"
            MensajeError          = $_.Exception.Message
        }
    }
}
