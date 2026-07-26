<#
.SYNOPSIS
    Modulo para recopilar informacion exclusiva de adaptadores Wi-Fi y Bluetooth.
.DESCRIPTION
    Laptop-Report - Modulo de Red y Conectividad Inalambrica.
    Obtiene el nombre y protocolo/tipo de Wi-Fi (Wi-Fi 6/5/4),
    asi como la presencia, nombre, estado y fabricante del dispositivo Bluetooth.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopNetworkInfo {
    <#
    .SYNOPSIS
        Obtiene informacion de conectividad inalambrica (Wi-Fi y Bluetooth).
    .DESCRIPTION
        Filtra adaptadores de red de tipo Wi-Fi / WLAN y dispositivos PnP de la clase Bluetooth.
    .OUTPUTS
        [PSCustomObject] Objeto con la especificacion de Wi-Fi y Bluetooth.
    .EXAMPLE
        $NetInfo = Get-LaptopNetworkInfo
    #>
    [CmdletBinding()]
    param()

    try {
        # --- 1. SECCION WI-FI ---
        $wifiObj = [PSCustomObject]@{
            Presente        = $false
            NombreAdaptador = "No detectado"
            TipoWiFi        = "N/A"
        }

        # Consultar adaptadores Wi-Fi via Get-NetAdapter
        $netAdapters = $null
        try {
            $netAdapters = Get-NetAdapter -ErrorAction SilentlyContinue
        } catch { $netAdapters = $null }

        $wifiAdapter = $null
        if ($netAdapters) {
            $wifiAdapter = @($netAdapters) | Where-Object {
                $_.InterfaceDescription -match "Wi-Fi|Wireless|WLAN|802\.11" -or $_.MediaType -match "802\.11|Wireless"
            } | Select-Object -First 1
        }

        if (-not $wifiAdapter) {
            try {
                $win32Net = Get-CimInstance -ClassName Win32_NetworkAdapter -ErrorAction SilentlyContinue
                $wifiAdapter = @($win32Net) | Where-Object {
                    $_.Name -match "Wi-Fi|Wireless|WLAN|802\.11" -or $_.AdapterType -match "Wireless"
                } | Select-Object -First 1
            } catch {}
        }

        if ($wifiAdapter) {
            $adapterName = if ($wifiAdapter.InterfaceDescription) { $wifiAdapter.InterfaceDescription } else { $wifiAdapter.Name }

            # Determinar Estandar / Protocolo Wi-Fi (Wi-Fi 6E, Wi-Fi 6, Wi-Fi 5, etc.)
            $wifiStandard = "Wi-Fi 4 (802.11n) o anterior"
            if ($adapterName -match "Wi-Fi 6E|AX210|AX211|AX1675") {
                $wifiStandard = "Wi-Fi 6E (802.11ax 6GHz)"
            } elseif ($adapterName -match "Wi-Fi 6|AX200|AX201|AX|802\.11ax") {
                $wifiStandard = "Wi-Fi 6 (802.11ax)"
            } elseif ($adapterName -match "Wi-Fi 5|AC|802\.11ac") {
                $wifiStandard = "Wi-Fi 5 (802.11ac)"
            } else {
                try {
                    $wlanOut = netsh wlan show interfaces 2>&1
                    if ($wlanOut -match "802\.11ax") { $wifiStandard = "Wi-Fi 6 (802.11ax)" }
                    elseif ($wlanOut -match "802\.11ac") { $wifiStandard = "Wi-Fi 5 (802.11ac)" }
                    elseif ($wlanOut -match "802\.11n") { $wifiStandard = "Wi-Fi 4 (802.11n)" }
                } catch {}
            }

            $wifiObj = [PSCustomObject]@{
                Presente        = $true
                NombreAdaptador = $adapterName.Trim()
                TipoWiFi        = $wifiStandard
            }
        }

        # --- 2. SECCION BLUETOOTH ---
        $btObj = [PSCustomObject]@{
            Presente          = $false
            NombreDispositivo = "No detectado"
            Estado            = "N/A"
            Fabricante        = "N/A"
        }

        try {
            $btDevices = Get-CimInstance -ClassName Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object {
                $_.PNPClass -eq "Bluetooth" -or $_.Service -match "BthUSB|BthA2dp|BthMini" -or ($_.Name -match "Bluetooth" -and $_.Name -notmatch "Enumerator|Virtual|RFCOMM")
            }

            if ($btDevices -and @($btDevices).Count -gt 0) {
                $mainBt = @($btDevices)[0]
                $btName = if ($mainBt.Name) { $mainBt.Name.Trim() } else { "Adaptador Bluetooth" }
                $btStatus = if ($mainBt.Status) { $mainBt.Status } else { "OK" }
                $btMfg = if ($mainBt.Manufacturer) { $mainBt.Manufacturer.Trim() } else { "Generico" }

                $btObj = [PSCustomObject]@{
                    Presente          = $true
                    NombreDispositivo = $btName
                    Estado            = $btStatus
                    Fabricante        = $btMfg
                }
            }
        } catch {}

        return [PSCustomObject]@{
            WiFi          = $wifiObj
            Bluetooth     = $btObj
            EstadoLectura = "OK"
            MensajeError  = $null
        }
    } catch {
        return [PSCustomObject]@{
            WiFi          = [PSCustomObject]@{ Presente = $false; NombreAdaptador = "N/A"; TipoWiFi = "N/A" }
            Bluetooth     = [PSCustomObject]@{ Presente = $false; NombreDispositivo = "N/A" }
            EstadoLectura = "ERROR"
            MensajeError  = $_.Exception.Message
        }
    }
}
