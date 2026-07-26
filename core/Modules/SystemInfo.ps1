<#
.SYNOPSIS
    Modulo para recopilar informacion del sistema operativo, chasis, BIOS/UEFI y hardware base.
.DESCRIPTION
    Laptop-Report - Modulo de Informacion del Sistema.
    Proporciona funciones para consultar datos esenciales de Win32_ComputerSystem, Win32_BIOS,
    Win32_OperatingSystem y Win32_SystemEnclosure devolviendo objetos estructurados.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopSystemInfo {
    <#
    .SYNOPSIS
        Obtiene los detalles relevantes identificativos y del sistema operativo de la laptop.
    .DESCRIPTION
        Recopila nombre de equipo, fabricante, modelo, tipo de chasis, modo de arranque (UEFI/Legacy),
        sistema operativo y arquitectura.
    .OUTPUTS
        [PSCustomObject] Objeto con la informacion relevante del sistema.
    .EXAMPLE
        $SysInfo = Get-LaptopSystemInfo
    #>
    [CmdletBinding()]
    param()

    try {
        # Consultar instancias CIM/WMI del sistema
        $compSys = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop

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

        # Retornar objeto estructurado únicamente con los campos relevantes solicitados
        return [PSCustomObject]@{
            NombreEquipo     = if ($compSys.Name) { $compSys.Name } else { $env:COMPUTERNAME }
            Fabricante       = if ($compSys.Manufacturer) { $compSys.Manufacturer.Trim() } else { "N/A" }
            Modelo           = if ($compSys.Model) { $compSys.Model.Trim() } else { "N/A" }
            TipoChasis       = $chassisTypeStr
            ModoBIOS         = $bootMode
            SistemaOperativo = if ($os.Caption) { $os.Caption.Trim() } else { "N/A" }
            Arquitectura     = if ($os.OSArchitecture) { $os.OSArchitecture } else { "N/A" }
            EstadoLectura    = "OK"
            MensajeError     = $null
        }
    } catch {
        return [PSCustomObject]@{
            NombreEquipo     = $env:COMPUTERNAME
            Fabricante       = "Error al consultar"
            Modelo           = "Error al consultar"
            TipoChasis       = "N/A"
            ModoBIOS         = "N/A"
            SistemaOperativo = "N/A"
            Arquitectura     = "N/A"
            EstadoLectura    = "ERROR"
            MensajeError     = $_.Exception.Message
        }
    }
}
