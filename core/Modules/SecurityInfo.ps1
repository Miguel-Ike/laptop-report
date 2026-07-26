<#
.SYNOPSIS
    MÃ³dulo para consultar exclusivamente la versiÃ³n y presencia del mÃ³dulo de plataforma segura TPM.
.DESCRIPTION
    Laptop-Report v1.0 - MÃ³dulo de Seguridad (TPM).
    Consulta la clase Win32_Tpm en la ruta root\cimv2\Security\MicrosoftTpm para obtener
    la versiÃ³n especificada de TPM (1.2 o 2.0), estado de activaciÃ³n y preparaciÃ³n del chip.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopSecurityInfo {
    <#
    .SYNOPSIS
        Obtiene informaciÃ³n del chip de seguridad TPM (Trusted Platform Module).
    .DESCRIPTION
        Consulta la versiÃ³n de especificaciÃ³n TPM (1.2 / 2.0), estado habilitado y activado.
    .OUTPUTS
        [PSCustomObject] Objeto con la informaciÃ³n de TPM.
    .EXAMPLE
        $SecInfo = Get-LaptopSecurityInfo
    #>
    [CmdletBinding()]
    param()

    try {
        $tpmPresent = $false
        $specVersion = "No Presente / Deshabilitado"
        $isEnabled = $false
        $isActivated = $false
        $isReady = $false
        $mfgVersion = "N/A"

        try {
            $tpm = Get-CimInstance -Namespace "root\cimv2\Security\MicrosoftTpm" -ClassName "Win32_Tpm" -ErrorAction SilentlyContinue
            if ($tpm) {
                $primaryTpm = @($tpm)[0]
                $tpmPresent = $true

                if ($primaryTpm.SpecVersion) {
                    $specVersion = $primaryTpm.SpecVersion.Trim()
                }

                # Evaluar propiedades de estado del chip TPM
                try {
                    if ($primaryTpm.IsEnabled -ne $null) { $isEnabled = [bool]$primaryTpm.IsEnabled() }
                    elseif ($primaryTpm.IsEnabled_InitialValue -ne $null) { $isEnabled = [bool]$primaryTpm.IsEnabled_InitialValue }
                } catch { $isEnabled = $true }

                try {
                    if ($primaryTpm.IsActivated -ne $null) { $isActivated = [bool]$primaryTpm.IsActivated() }
                    elseif ($primaryTpm.IsActivated_InitialValue -ne $null) { $isActivated = [bool]$primaryTpm.IsActivated_InitialValue }
                } catch { $isActivated = $true }

                try {
                    if ($primaryTpm.IsReady -ne $null) { $isReady = [bool]$primaryTpm.IsReady() }
                } catch { $isReady = $true }

                if ($primaryTpm.ManufacturerVersion) {
                    $mfgVersion = $primaryTpm.ManufacturerVersion.Trim()
                }
            }
        } catch {
            $tpmPresent = $false
            $specVersion = "No disponible o sin permisos"
        }

        # Formatear amigablemente la versiÃ³n de TPM (ej. 2.0 o 1.2)
        $shortVersion = $specVersion
        if ($specVersion -match "2\.0") {
            $shortVersion = "TPM 2.0"
        } elseif ($specVersion -match "1\.2") {
            $shortVersion = "TPM 1.2"
        }

        return [PSCustomObject]@{
            TPMPresente       = $tpmPresent
            VersionTPM        = $shortVersion
            VersionEspecifica = $specVersion
            Habilitado        = $isEnabled
            Activado          = $isActivated
            ListoParaUso      = $isReady
            VersionFabricante = $mfgVersion
            EstadoLectura     = "OK"
            MensajeError      = $null
        }
    } catch {
        return [PSCustomObject]@{
            TPMPresente       = $false
            VersionTPM        = "N/A"
            VersionEspecifica = "N/A"
            Habilitado        = $false
            Activado          = $false
            ListoParaUso      = $false
            VersionFabricante = "N/A"
            EstadoLectura     = "ERROR"
            MensajeError      = $_.Exception.Message
        }
    }
}
