<#
.SYNOPSIS
    MÃ³dulo para recopilar informaciÃ³n de almacenamiento fÃ­sico (Discos FÃ­sicos).
.DESCRIPTION
    Laptop-Report v1.0 - MÃ³dulo de Almacenamiento.
    Utiliza Get-PhysicalDisk y Win32_DiskDrive para obtener la lista de unidades de disco
    fÃ­sico (SSD, NVMe, HDD), su capacidad, tipo de bus y estado de salud. No incluye particiones.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopStorageInfo {
    <#
    .SYNOPSIS
        Obtiene la informaciÃ³n de todos los discos fÃ­sicos conectados a la laptop.
    .DESCRIPTION
        Consulta las unidades fÃ­sicas a travÃ©s de Get-PhysicalDisk de Storage module de PowerShell
        o fallback con Win32_DiskDrive.
    .OUTPUTS
        [PSCustomObject] Objeto con la colecciÃ³n de discos fÃ­sicos.
    .EXAMPLE
        $Storage = Get-LaptopStorageInfo
    #>
    [CmdletBinding()]
    param()

    try {
        $diskList = @()

        # Intentar obtener mediante cmdlet Get-PhysicalDisk (Storage module nativo)
        $physicalDisks = $null
        try {
            $physicalDisks = Get-PhysicalDisk -ErrorAction SilentlyContinue
        } catch {
            $physicalDisks = $null
        }

        if ($physicalDisks -and @($physicalDisks).Count -gt 0) {
            foreach ($pd in $physicalDisks) {
                $capGB = if ($pd.Size) { [math]::Round([int64]$pd.Size / 1GB, 2) } else { 0 }
                $media = if ($pd.MediaType) { $pd.MediaType.ToString() } else { "Unspecified" }
                $bus = if ($pd.BusType) { $pd.BusType.ToString() } else { "N/A" }
                
                # Detectar NVMe explÃ­citamente si MediaType es Unspecified pero BusType es NVMe o el modelo lo indica
                if ($media -eq "Unspecified" -or $media -eq "0") {
                    if ($bus -eq "NVMe" -or $pd.Model -match "NVMe|SSD") {
                        $media = "SSD (NVMe)"
                    } else {
                        $media = "Desconocido/SSD"
                    }
                } elseif ($media -eq "SSD" -and $bus -eq "NVMe") {
                    $media = "SSD (NVMe)"
                }

                $health = if ($pd.HealthStatus) { $pd.HealthStatus.ToString() } else { "Unknown" }
                $opStatus = if ($pd.OperationalStatus) { ($pd.OperationalStatus -join ", ") } else { "OK" }

                $diskList += [PSCustomObject]@{
                    NumeroDisco   = if ($pd.DeviceId) { $pd.DeviceId } else { $pd.FriendlyName }
                    Modelo        = if ($pd.Model) { $pd.Model.Trim() } else { $pd.FriendlyName.Trim() }
                    TipoMedia     = $media
                    CapacidadGB   = $capGB
                    BusType       = $bus
                    EstadoSalud   = $health
                    EstadoOp      = $opStatus
                }
            }
        } else {
            # Fallback a CIM Win32_DiskDrive
            $win32Disks = Get-CimInstance -ClassName Win32_DiskDrive -ErrorAction Stop
            foreach ($wd in $win32Disks) {
                $capGB = if ($wd.Size) { [math]::Round([int64]$wd.Size / 1GB, 2) } else { 0 }
                $bus = if ($wd.InterfaceType) { $wd.InterfaceType.Trim() } else { "N/A" }
                
                $media = "HDD"
                if ($wd.Model -match "SSD|NVMe|Flash" -or $bus -match "NVMe") {
                    $media = "SSD"
                }

                $diskList += [PSCustomObject]@{
                    NumeroDisco   = if ($wd.Index -ne $null) { $wd.Index } else { "0" }
                    Modelo        = if ($wd.Model) { $wd.Model.Trim() } else { "Disco FÃ­sico" }
                    TipoMedia     = $media
                    CapacidadGB   = $capGB
                    BusType       = $bus
                    EstadoSalud   = if ($wd.Status) { $wd.Status } else { "OK" }
                    EstadoOp      = "OK"
                }
            }
        }

        return [PSCustomObject]@{
            TotalDiscos   = @($diskList).Count
            DiscosFisicos = $diskList
            EstadoLectura = "OK"
            MensajeError  = $null
        }
    } catch {
        return [PSCustomObject]@{
            TotalDiscos   = 0
            DiscosFisicos = @()
            EstadoLectura = "ERROR"
            MensajeError  = $_.Exception.Message
        }
    }
}
