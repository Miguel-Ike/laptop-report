<#
.SYNOPSIS
    Modulo para recopilar informacion de la tarjeta grafica principal y detalles de la pantalla integrada/principal.
.DESCRIPTION
    Laptop-Report v1.0 - Modulo Grafico.
    Obtiene la GPU principal, VRAM, version de driver, resolucion actual de pantalla
    y dimensiones fisicas/pulgadas de la pantalla principal a traves de Win32_VideoController y root\wmi.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopGraphicsInfo {
    <#
    .SYNOPSIS
        Obtiene detalles de la GPU y de la resolucion y tamano fisico de la pantalla principal.
    .DESCRIPTION
        Consulta Win32_VideoController para la tarjeta grafica y resolucion, y root\wmi para
        las dimensiones fisicas en centimetros y tamano diagonal en pulgadas.
    .OUTPUTS
        [PSCustomObject] Objeto con tarjeta grafica y pantalla principal.
    .EXAMPLE
        $Graphics = Get-LaptopGraphicsInfo
    #>
    [CmdletBinding()]
    param()

    try {
        # 1. Adaptador Grafico Principal
        $gpus = Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop
        $primaryGpu = $gpus[0]

        # VRAM
        $vramBytes = if ($primaryGpu.AdapterRAM) { [int64]$primaryGpu.AdapterRAM } else { 0 }
        $vramMB = [math]::Round($vramBytes / 1MB, 0)
        $vramGB = [math]::Round($vramBytes / 1GB, 2)
        $vramStr = if ($vramGB -ge 1) { "$vramGB GB ($vramMB MB)" } elseif ($vramMB -gt 0) { "$vramMB MB" } else { "Compartida / Dinamica" }

        $gpuObj = [PSCustomObject]@{
            Nombre             = if ($primaryGpu.Name) { $primaryGpu.Name.Trim() } else { "Desconocido" }
            VRAM               = $vramStr
            VersionControlador = if ($primaryGpu.DriverVersion) { $primaryGpu.DriverVersion.Trim() } else { "N/A" }
            FechaControlador   = if ($primaryGpu.DriverDate) { $primaryGpu.DriverDate.ToString("yyyy-MM-dd") } else { "N/A" }
        }

        # 2. Resolucion de Pantalla Principal
        $resolutionStr = "No disponible"
        if ($primaryGpu.CurrentHorizontalResolution -and $primaryGpu.CurrentVerticalResolution) {
            $refresh = if ($primaryGpu.CurrentRefreshRate) { " @ $($primaryGpu.CurrentRefreshRate)Hz" } else { "" }
            $resolutionStr = "$($primaryGpu.CurrentHorizontalResolution) x $($primaryGpu.CurrentVerticalResolution)$refresh"
        } elseif ($primaryGpu.VideoModeDescription) {
            $resolutionStr = $primaryGpu.VideoModeDescription.Trim()
        }

        # 3. Tamano Fisico de la Pantalla Principal (via WmiMonitorBasicDisplayParams)
        $anchoCm = 0
        $altoCm = 0
        $pulgadasStr = "No disponible"

        try {
            $monParams = Get-CimInstance -Namespace "root\wmi" -ClassName "WmiMonitorBasicDisplayParams" -ErrorAction SilentlyContinue
            if ($monParams) {
                $activeMon = @($monParams) | Where-Object { $_.Active -eq $true } | Select-Object -First 1
                if (-not $activeMon) { $activeMon = @($monParams)[0] }

                if ($activeMon -and $activeMon.MaxHorizontalImageSize -gt 0 -and $activeMon.MaxVerticalImageSize -gt 0) {
                    $anchoCm = [int]$activeMon.MaxHorizontalImageSize
                    $altoCm = [int]$activeMon.MaxVerticalImageSize
                    
                    # Diagonal en pulgadas = Sqrt(w^2 + h^2) / 2.54
                    $diagCm = [math]::Sqrt([math]::Pow($anchoCm, 2) + [math]::Pow($altoCm, 2))
                    $diagInches = [math]::Round($diagCm / 2.54, 1)
                    $pulgadasStr = "$diagInches pulgadas ($anchoCm cm x $altoCm cm)"
                }
            }
        } catch {
            $pulgadasStr = "No disponible"
        }

        $screenObj = [PSCustomObject]@{
            ResolucionActual = $resolutionStr
            TamanoPulgadas   = $pulgadasStr
            AnchoCm          = if ($anchoCm -gt 0) { $anchoCm } else { "N/A" }
            AltoCm           = if ($altoCm -gt 0) { $altoCm } else { "N/A" }
        }

        return [PSCustomObject]@{
            TarjetaGrafica    = $gpuObj
            PantallaPrincipal = $screenObj
            EstadoLectura     = "OK"
            MensajeError      = $null
        }
    } catch {
        return [PSCustomObject]@{
            TarjetaGrafica    = [PSCustomObject]@{ Nombre = "N/A"; VRAM = "N/A"; VersionControlador = "N/A" }
            PantallaPrincipal = [PSCustomObject]@{ ResolucionActual = "N/A"; TamanoPulgadas = "N/A" }
            EstadoLectura     = "ERROR"
            MensajeError      = $_.Exception.Message
        }
    }
}
