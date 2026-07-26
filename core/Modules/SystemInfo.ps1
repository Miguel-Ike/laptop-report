<#
.SYNOPSIS
    Modulo para recopilar informacion del sistema operativo, chasis, BIOS/UEFI y hardware base.
.DESCRIPTION
    Laptop-Report v1.0 - Modulo de Informacion del Sistema.
    Proporciona funciones para consultar datos de Win32_ComputerSystem, Win32_BIOS,
    Win32_OperatingSystem y Win32_SystemEnclosure devolviendo objetos estructurados.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopSystemInfo {
    <#
    .SYNOPSIS
        Obtiene detalles identificativos y del sistema operativo de la laptop.
    .DESCRIPTION
        Recopila fabricante, modelo, numero de serie, version de BIOS, modo de arranque (UEFI/Legacy),
        detalles del sistema operativo y tiempo de actividad.
    .OUTPUTS
        [PSCustomObject] Objeto con la informacion general del sistema.
    .EXAMPLE
        $SysInfo = Get-LaptopSystemInfo
    #>
    [CmdletBinding()]
    param()

    try {
        # Consultar instancias CIM/WMI del sistema
        $compSys = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
        $bios = Get-CimInstance -ClassName Win32_BIOS -ErrorAction Stop
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        
        # UUID del sistema
        $sysProduct = $null
        try {
            $sysProduct = Get-CimInstance -ClassName Win32_ComputerSystemProduct -ErrorAction SilentlyContinue
        } catch { $sysProduct = $null }

        # Tipo de Chasis / Enclosure
        $chassisTypeStr = "Desconocido"
        try {
            $enclosure = Get-CimInstance -ClassName Win32_SystemEnclosure -ErrorAction SilentlyContinue
            if ($enclosure -and $enclosure.ChassisTypes) {
                $chassisMap = @{
                    1 = "Otro"; 2 = "Desconocido"; 3 = "Desktop"; 4 = "Low Profile Desktop"; 5 = "Pizza Box";
                    6 = "Mini Tower"; 7 = "Tower"; 8 = "Portable"; 9 = "Laptop"; 10 = "Notebook";
                    11 = "Hand Held"; 12 = "Docking Station"; 13 = "All in One"; 14 = "Sub Notebook";
                    30 = "Tablet"; 31 = "Convertible"; 32 = "Detachable"
                }
                $types = @()
                foreach ($t in $enclosure.ChassisTypes) {
                    if ($chassisMap.ContainsKey([int]$t)) { $types += $chassisMap[[int]$t] }
                    else { $types += "Tipo $t" }
                }
                $chassisTypeStr = $types -join ", "
            }
        } catch {
            $chassisTypeStr = "No disponible"
        }

        # Modo de arranque (UEFI vs Legacy)
        $bootMode = "Legacy / BIOS"
        try {
            $null = Confirm-SecureBootUEFI -ErrorAction Stop
            $bootMode = "UEFI"
        } catch [System.Management.Automation.CmdletInvocationException] {
            if ($_.Exception.Message -match "not supported" -or $_.Exception.InnerException.Message -match "not supported") {
                $bootMode = "Legacy / BIOS"
            } else {
                $bootMode = "UEFI"
            }
        } catch {
            if ($env:firmware_type -eq "UEFI") {
                $bootMode = "UEFI"
            } elseif (Test-Path "HKLM:\System\CurrentControlSet\Control\SecureBoot\State") {
                $bootMode = "UEFI"
            } else {
                $bootMode = "Legacy / BIOS"
            }
        }

        # Calcular tiempo de actividad (Uptime) en formato limpio sin acentos propensos a desalineacion
        $uptimeStr = "No disponible"
        if ($os.LastBootUpTime) {
            $uptimeSpan = (Get-Date) - $os.LastBootUpTime
            $uptimeStr = "{0} dias, {1} horas, {2} minutos" -f $uptimeSpan.Days, $uptimeSpan.Hours, $uptimeSpan.Minutes
        }

        # Formatear fecha de instalacion
        $installDateStr = "No disponible"
        if ($os.InstallDate) {
            $installDateStr = $os.InstallDate.ToString("yyyy-MM-dd HH:mm:ss")
        }

        # Retornar objeto estructurado
        return [PSCustomObject]@{
            NombreEquipo      = if ($compSys.Name) { $compSys.Name } else { $env:COMPUTERNAME }
            Fabricante        = if ($compSys.Manufacturer) { $compSys.Manufacturer.Trim() } else { "N/A" }
            Modelo            = if ($compSys.Model) { $compSys.Model.Trim() } else { "N/A" }
            NumeroSerie       = if ($bios.SerialNumber) { $bios.SerialNumber.Trim() } else { "N/A" }
            UUID              = if ($sysProduct -and $sysProduct.UUID) { $sysProduct.UUID.Trim() } else { "N/A" }
            TipoChasis        = $chassisTypeStr
            VersionBIOS       = if ($bios.SMBIOSBIOSVersion) { $bios.SMBIOSBIOSVersion.Trim() } else { "N/A" }
            FechaBIOS         = if ($bios.ReleaseDate) { $bios.ReleaseDate.ToString("yyyy-MM-dd") } else { "N/A" }
            ModoBIOS          = $bootMode
            SistemaOperativo  = if ($os.Caption) { $os.Caption.Trim() } else { "N/A" }
            Arquitectura      = if ($os.OSArchitecture) { $os.OSArchitecture } else { "N/A" }
            VersionOS         = if ($os.Version) { "$($os.Version) (Build $($os.BuildNumber))" } else { "N/A" }
            FechaInstalacion  = $installDateStr
            TiempoActividad   = $uptimeStr
            EstadoLectura     = "OK"
            MensajeError      = $null
        }
    } catch {
        return [PSCustomObject]@{
            NombreEquipo      = $env:COMPUTERNAME
            Fabricante        = "Error al consultar"
            Modelo            = "Error al consultar"
            NumeroSerie       = "N/A"
            UUID              = "N/A"
            TipoChasis        = "N/A"
            VersionBIOS       = "N/A"
            FechaBIOS         = "N/A"
            ModoBIOS          = "N/A"
            SistemaOperativo  = "N/A"
            Arquitectura      = "N/A"
            VersionOS         = "N/A"
            FechaInstalacion  = "N/A"
            TiempoActividad   = "N/A"
            EstadoLectura     = "ERROR"
            MensajeError      = $_.Exception.Message
        }
    }
}
