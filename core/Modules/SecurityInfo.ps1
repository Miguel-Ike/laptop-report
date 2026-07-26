<#
.SYNOPSIS
    Modulo para consultar exclusivamente la presencia y version del chip TPM.
.DESCRIPTION
    Laptop-Report - Modulo de Seguridad (TPM).
    Consulta la clase Win32_Tpm en la ruta root\cimv2\Security\MicrosoftTpm para obtener
    la presencia del chip TPM y su version de especificación (ej. TPM 2.0 / TPM 1.2).
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopSecurityInfo {
    <#
    .SYNOPSIS
        Obtiene la presencia y version del chip de seguridad TPM.
    .DESCRIPTION
        Consulta la especificacion TPM (1.2 / 2.0 / Deshabilitado).
    .OUTPUTS
        [PSCustomObject] Objeto con la información relevante de TPM.
    .EXAMPLE
        $SecInfo = Get-LaptopSecurityInfo
    #>
    [CmdletBinding()]
    param()

    try {
        $tpmPresent = $false
        $specVersion = "No Presente / Deshabilitado"

        try {
            $tpm = Get-CimInstance -Namespace "root\cimv2\Security\MicrosoftTpm" -ClassName "Win32_Tpm" -ErrorAction SilentlyContinue
            if ($tpm) {
                $primaryTpm = @($tpm)[0]
                $tpmPresent = $true

                if ($primaryTpm.SpecVersion) {
                    $specVersion = $primaryTpm.SpecVersion.Trim()
                }
            }
        } catch {
            $tpmPresent = $false
            $specVersion = "No disponible o sin permisos"
        }

        # Formatear amigablemente la versión de TPM
        $shortVersion = $specVersion
        if ($specVersion -match "2\.0") {
            $shortVersion = "TPM 2.0"
        } elseif ($specVersion -match "1\.2") {
            $shortVersion = "TPM 1.2"
        }

        return [PSCustomObject]@{
            TPMPresente   = $tpmPresent
            VersionTPM    = $shortVersion
            EstadoLectura = "OK"
            MensajeError  = $null
        }
    } catch {
        return [PSCustomObject]@{
            TPMPresente   = $false
            VersionTPM    = "N/A"
            EstadoLectura = "ERROR"
            MensajeError  = $_.Exception.Message
        }
    }
}
