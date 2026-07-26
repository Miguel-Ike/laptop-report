<#
.SYNOPSIS
    MÃ³dulo para recopilar la salud, estado y mÃ©tricas de la baterÃ­a de laptops.
.DESCRIPTION
    Laptop-Report v1.0 - MÃ³dulo de BaterÃ­a.
    Obtiene estado de carga, capacidad de diseÃ±o vs actual, porcentaje de salud,
    nivel de desgaste y presencia de baterÃ­a usando Win32_Battery y CIM root\wmi.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopBatteryInfo {
    <#
    .SYNOPSIS
        Obtiene informaciÃ³n completa de salud y estado de la baterÃ­a de la laptop.
    .DESCRIPTION
        Consulta Win32_Battery y las clases WMI root\wmi (BatteryFullChargedCapacity, BatteryStaticData)
        para calcular la capacidad original mWh, capacidad mÃ¡xima actual mWh, salud % y desgaste %.
    .OUTPUTS
        [PSCustomObject] Objeto con las mÃ©tricas de la baterÃ­a.
    .EXAMPLE
        $Battery = Get-LaptopBatteryInfo
    #>
    [CmdletBinding()]
    param()

    try {
        $win32Bat = Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue

        if (-not $win32Bat) {
            # Verificar si existe alguna baterÃ­a registrada en el sistema
            return [PSCustomObject]@{
                TieneBateria          = $false
                EstadoConexion        = "Sin BaterÃ­a / PC Escritorio"
                PorcentajeCarga       = "N/A"
                CapacidadDisenomWh    = "N/A"
                CapacidadActualmWh    = "N/A"
                PorcentajeSalud       = "N/A"
                NivelDesgaste         = "N/A"
                CiclosCarga           = "N/A"
                EstadoLectura         = "OK"
                MensajeError          = "No se detectÃ³ baterÃ­a en este sistema."
            }
        }

        $primaryBat = @($win32Bat)[0]

        # Estado de la baterÃ­a (Cargando, Desconectado, Conectado)
        $statusMap = @{
            1 = "Descargando"; 2 = "Conectado a CA (Cargando)"; 3 = "Carga Completa (Conectado a CA)";
            4 = "Carga Baja"; 5 = "Carga CrÃ­tica"; 6 = "Cargando"; 7 = "Cargando y Alta";
            8 = "Cargando y Baja"; 9 = "Cargando y CrÃ­tica"; 10 = "Indefinido"; 11 = "Parcialmente Cargado"
        }
        $batteryStatusStr = if ($primaryBat.BatteryStatus -and $statusMap.ContainsKey([int]$primaryBat.BatteryStatus)) {
            $statusMap[[int]$primaryBat.BatteryStatus]
        } else { "Conectado / En Uso" }

        $chargePct = if ($primaryBat.EstimatedChargeRemaining -ne $null) { "$($primaryBat.EstimatedChargeRemaining)%" } else { "N/A" }

        # Obtener capacidades precisas mWh desde namespace root\wmi
        $designCapMWh = 0
        $fullCapMWh = 0
        $cycleCount = "N/A"

        try {
            $fullCapObj = Get-CimInstance -Namespace "root\wmi" -ClassName "BatteryFullChargedCapacity" -ErrorAction SilentlyContinue
            if ($fullCapObj -and $fullCapObj.FullChargedCapacity) {
                $fullCapMWh = [int]$fullCapObj.FullChargedCapacity
            }

            $staticDataObj = Get-CimInstance -Namespace "root\wmi" -ClassName "BatteryStaticData" -ErrorAction SilentlyContinue
            if ($staticDataObj) {
                $firstStatic = @($staticDataObj)[0]
                if ($firstStatic.DesignedCapacity) {
                    $designCapMWh = [int]$firstStatic.DesignedCapacity
                }
            }

            # Consultar ciclos si la clase BatteryCycleCount existe
            $cycleObj = Get-CimInstance -Namespace "root\wmi" -ClassName "BatteryCycleCount" -ErrorAction SilentlyContinue
            if ($cycleObj -and $cycleObj.CycleCount) {
                $cycleCount = [int]$cycleObj.CycleCount
            }
        } catch {
            # Fallback en caso de que WMI root\wmi estÃ© restringido
        }

        # Si no se obtuvieron mWh de root\wmi, revisar si Win32_Battery los proporciona
        if ($designCapMWh -eq 0 -and $primaryBat.DesignCapacity) {
            $designCapMWh = [int]$primaryBat.DesignCapacity
        }

        # Calcular Porcentaje de Salud y Nivel de Desgaste
        $healthPctStr = "N/A"
        $wearLevelStr = "N/A"

        if ($designCapMWh -gt 0 -and $fullCapMWh -gt 0) {
            $healthRatio = ($fullCapMWh / $designCapMWh) * 100
            if ($healthRatio -gt 100) { $healthRatio = 100 } # Ajustar si reporta valor ligeramente superior
            
            $healthPct = [math]::Round($healthRatio, 1)
            $wearLevel = [math]::Round(100 - $healthPct, 1)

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
