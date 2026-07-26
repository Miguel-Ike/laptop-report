<#
.SYNOPSIS
    Modulo para recopilar informacion de la tarjeta grafica principal y detalles de la pantalla integrada/principal.
.DESCRIPTION
    Laptop-Report - Modulo Grafico.
    Obtiene la GPU principal, VRAM, resolucion actual de pantalla, frecuencia de refresco
    y tamano fisico en pulgadas a traves de Win32_VideoController y root\wmi.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopGraphicsInfo {
    <#
    .SYNOPSIS
        Obtiene detalles de la GPU y de la resolucion, frecuencia y tamano fisico en pulgadas de la pantalla principal.
    .DESCRIPTION
        Consulta Win32_VideoController para la tarjeta grafica y resolucion/frecuencia, y root\wmi para
        el tamano diagonal en pulgadas.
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
            Nombre = if ($primaryGpu.Name) { $primaryGpu.Name.Trim() } else { "Desconocido" }
            VRAM   = $vramStr
        }

        # 2. Resolucion y Frecuencia de Pantalla Principal
        $resolutionStr = "No disponible"
        $refreshStr = "No disponible"

        if ($primaryGpu.CurrentHorizontalResolution -and $primaryGpu.CurrentVerticalResolution) {
            $resolutionStr = "$($primaryGpu.CurrentHorizontalResolution) x $($primaryGpu.CurrentVerticalResolution)"
        } elseif ($primaryGpu.VideoModeDescription -match "(\d+\s*x\s*\d+)") {
            $resolutionStr = $Matches[1]
        }

        if ($primaryGpu.CurrentRefreshRate) {
            $refreshStr = "$($primaryGpu.CurrentRefreshRate) Hz"
        }

        # 3. Tamano Fisico en Pulgadas (via WmiMonitorBasicDisplayParams)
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
                    $diagInches = [math]::Round($diagCm / 2.54, 0)
                    $pulgadasStr = "$diagInches pulgadas"
                }
            }
        } catch {
            $pulgadasStr = "No disponible"
        }

        $screenObj = [PSCustomObject]@{
            ResolucionActual = $resolutionStr
            Frecuencia       = $refreshStr
            TamanoPulgadas   = $pulgadasStr
        }

        return [PSCustomObject]@{
            TarjetaGrafica    = $gpuObj
            PantallaPrincipal = $screenObj
            EstadoLectura     = "OK"
            MensajeError      = $null
        }
    } catch {
        return [PSCustomObject]@{
            TarjetaGrafica    = [PSCustomObject]@{ Nombre = "N/A"; VRAM = "N/A" }
            PantallaPrincipal = [PSCustomObject]@{ ResolucionActual = "N/A"; Frecuencia = "N/A"; TamanoPulgadas = "N/A" }
            EstadoLectura     = "ERROR"
            MensajeError      = $_.Exception.Message
        }
    }
}
