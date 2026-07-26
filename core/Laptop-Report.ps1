<#
.SYNOPSIS
    Laptop-Report v1.0 - Herramienta Profesional de InspecciÃ³n TÃ©cnica de Laptops.
.DESCRIPTION
    Script principal de entrada y orquestador del proyecto Laptop-Report v1.0.
    Ejecutable directamente desde una memoria USB sin instalaciÃ³n de software adicional.
    Recopila informaciÃ³n mediante mÃ³dulos PowerShell independientes y genera automÃ¡ticamente
    un informe tÃ©cnico profesional en formato TXT estructurado.

.PARAMETER OutputPath
    Ruta de destino opcional donde se guardarÃ¡ el informe TXT.
    Si no se especifica, se guardarÃ¡ en la carpeta 'Reports' del directorio raÃ­z.

.PARAMETER ShowReport
    Abre automÃ¡ticamente el informe TXT generado con el visor predeterminado. (Por defecto: Activo)

.PARAMETER Quiet
    Si se especifica, omite las salidas visuales de progreso en consola.

.NOTES
    VersiÃ³n: 1.0
    Requisitos: PowerShell 5.1+ (Windows 10 / Windows 11)
    Autor: Antigravity AI & Team
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false, Position = 0)]
    [string]$OutputPath,

    [Parameter(Mandatory = $false)]
    [switch]$ShowReport = $true,

    [Parameter(Mandatory = $false)]
    [switch]$Quiet
)

# Configurar preferencia de error y codificaciÃ³n
$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# Determinar directorio raÃ­z del script (soporte para memoria USB)
$scriptDir = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($scriptDir)) {
    $scriptDir = (Get-Location).Path
}

function Show-Header {
    if ($Quiet) { return }
    Write-Host "" -ForegroundColor Cyan
    Write-Host "================================================================================" -ForegroundColor Cyan
    Write-Host "                LAPTOP-REPORT v1.0 - AUDITORIA TECNICA DE LAPTOPS               " -ForegroundColor Yellow
    Write-Host "================================================================================" -ForegroundColor Cyan
    Write-Host " Ejecutandose desde: $scriptDir" -ForegroundColor Gray
    Write-Host " Fecha y Hora      : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Gray
    Write-Host "================================================================================" -ForegroundColor Cyan
    Write-Host ""
}

function Load-Modules {
    param([string]$BaseDir)

    $modulesPath = Join-Path -Path $BaseDir -ChildPath "Modules"
    $moduleFiles = @(
        "SystemInfo.ps1",
        "HardwareInfo.ps1",
        "StorageInfo.ps1",
        "GraphicsInfo.ps1",
        "BatteryInfo.ps1",
        "NetworkInfo.ps1",
        "SecurityInfo.ps1"
    )

    foreach ($file in $moduleFiles) {
        $filePath = Join-Path -Path $modulesPath -ChildPath $file
        if (Test-Path -Path $filePath) {
            try {
                . $filePath
                if (-not $Quiet) {
                    Write-Host " [+] Modulo cargado correctamente: " -NoNewline -ForegroundColor Green
                    Write-Host "$file" -ForegroundColor White
                }
            } catch {
                Write-Error " [!] Error al cargar el modulo $file : $($_.Exception.Message)"
            }
        } else {
            Write-Error " [!] No se encontro el modulo requerido: $filePath"
        }
    }

    # Cargar script generador de reporte (Report.ps1)
    $reportScriptPath = Join-Path -Path $BaseDir -ChildPath "Report.ps1"
    if (Test-Path -Path $reportScriptPath) {
        try {
            . $reportScriptPath
            if (-not $Quiet) {
                Write-Host " [+] Modulo de reporte cargado: " -NoNewline -ForegroundColor Green
                Write-Host "Report.ps1" -ForegroundColor White
            }
        } catch {
            Write-Error " [!] Error al cargar Report.ps1: $($_.Exception.Message)"
        }
    } else {
        Write-Error " [!] No se encontro Report.ps1 en: $reportScriptPath"
    }
}

# --- EJECUCIÃ“N PRINCIPAL ---
try {
    Show-Header
    
    if (-not $Quiet) {
        Write-Host "[1/3] Cargando arquitectura de modulos..." -ForegroundColor Cyan
    }
    . Load-Modules -BaseDir $scriptDir
    if (-not $Quiet) { Write-Host "" }

    if (-not $Quiet) {
        Write-Host "[2/3] Inspeccionando subsistemas del equipo..." -ForegroundColor Cyan
    }

    # 1. Sistema
    if (-not $Quiet) { Write-Host " -> Consultando informacion del sistema y BIOS..." -NoNewline -ForegroundColor Gray }
    $sysData = Get-LaptopSystemInfo
    if (-not $Quiet) { Write-Host " [OK]" -ForegroundColor Green }

    # 2. Hardware
    if (-not $Quiet) { Write-Host " -> Inspeccionando CPU, RAM y Placa Base..." -NoNewline -ForegroundColor Gray }
    $hwData = Get-LaptopHardwareInfo
    if (-not $Quiet) { Write-Host " [OK]" -ForegroundColor Green }

    # 3. Almacenamiento
    if (-not $Quiet) { Write-Host " -> Evaluando unidades de disco fisico..." -NoNewline -ForegroundColor Gray }
    $stData = Get-LaptopStorageInfo
    if (-not $Quiet) { Write-Host " [OK]" -ForegroundColor Green }

    # 4. GrÃ¡ficos
    if (-not $Quiet) { Write-Host " -> Analizando GPU y resolucion/pantalla..." -NoNewline -ForegroundColor Gray }
    $gfxData = Get-LaptopGraphicsInfo
    if (-not $Quiet) { Write-Host " [OK]" -ForegroundColor Green }

    # 5. BaterÃ­a
    if (-not $Quiet) { Write-Host " -> Verificando estado y desgaste de bateria..." -NoNewline -ForegroundColor Gray }
    $batData = Get-LaptopBatteryInfo
    if (-not $Quiet) { Write-Host " [OK]" -ForegroundColor Green }

    # 6. Red
    if (-not $Quiet) { Write-Host " -> Auditando adaptadores Wi-Fi y Bluetooth..." -NoNewline -ForegroundColor Gray }
    $netData = Get-LaptopNetworkInfo
    if (-not $Quiet) { Write-Host " [OK]" -ForegroundColor Green }

    # 7. Seguridad
    if (-not $Quiet) { Write-Host " -> Verificando estado del chip TPM..." -NoNewline -ForegroundColor Gray }
    $secData = Get-LaptopSecurityInfo
    if (-not $Quiet) { Write-Host " [OK]" -ForegroundColor Green }

    # Consolidar Objeto Maestro de AuditorÃ­a
    $AuditData = [PSCustomObject]@{
        FechaAuditoria = Get-Date
        Herramienta    = "Laptop-Report v1.0"
        Sistema        = $sysData
        Hardware       = $hwData
        Almacenamiento = $stData
        Graficos       = $gfxData
        Bateria        = $batData
        Red            = $netData
        Seguridad      = $secData
    }

    if (-not $Quiet) { Write-Host "" }
    if (-not $Quiet) {
        Write-Host "[3/3] Generando informe tecnico TXT..." -ForegroundColor Cyan
    }

    # Invocar al Ãºnico mÃ³dulo encargado de escribir el TXT
    $reportResult = Export-LaptopReportTxt -AuditData $AuditData -OutputPath $OutputPath

    if ($reportResult.Exito) {
        if (-not $Quiet) {
            Write-Host " [OK] Informe generado exitosamente en:" -ForegroundColor Green
            Write-Host "      $($reportResult.RutaArchivo)" -ForegroundColor Yellow
            Write-Host "      Total lineas: $($reportResult.TotalLineas) | Tamano: $([math]::Round($reportResult.TamanoBytes / 1KB, 2)) KB" -ForegroundColor Gray
            Write-Host ""
            Write-Host "================================================================================" -ForegroundColor Cyan
            Write-Host "                  AUDITORIA COMPLETADA DE FORMA SATISFACTORIA                  " -ForegroundColor Green
            Write-Host "================================================================================" -ForegroundColor Cyan
            Write-Host ""
        }

        # Abrir reporte automÃ¡ticamente
        if ($ShowReport) {
            $reportFile = $reportResult.RutaArchivo
            if (-not $Quiet) {
                Write-Host " -> Abriendo el informe en el Bloc de Notas..." -ForegroundColor Green
            }
            try {
                Start-Process -FilePath "notepad.exe" -ArgumentList "`"$reportFile`""
            } catch {
                Invoke-Item -Path $reportFile
            }
            Start-Sleep -Milliseconds 500
        }

        return $reportResult
    } else {
        $errMsg = $reportResult.MensajeError
        Write-Error " [!] Error al exportar el informe TXT: $errMsg"
        return $reportResult
    }

} catch {
    $err = $_.Exception.Message
    Write-Error " [!] Ocurrio una excepcion fatal durante la ejecucion de Laptop-Report: $err"
}
