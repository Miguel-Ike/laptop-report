<#
.SYNOPSIS
    Modulo para recopilar informacion de hardware principal: Procesador (CPU), Memoria (RAM) y Placa Base.
.DESCRIPTION
    Laptop-Report - Modulo de Hardware Principal.
    Obtiene metricas detalladas de Win32_Processor, Win32_PhysicalMemory, Win32_PhysicalMemoryArray
    y Win32_BaseBoard en objetos estructurados.
.NOTES
    Compatible con PowerShell 5.1+ en Windows 10 y Windows 11.
#>

function Get-LaptopProcessorInfo {
    <#
    .SYNOPSIS
        Obtiene informacion detallada sobre el procesador de la laptop.
    .DESCRIPTION
        Consulta Win32_Processor para obtener el modelo, núcleos físicos,
        hilos lógicos, frecuencia base y frecuencia máxima.
    .OUTPUTS
        [PSCustomObject] Objeto con la especificación del procesador.
    #>
    [CmdletBinding()]
    param()

    try {
        $cpus = Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop
        $primaryCpu = $cpus[0]

        $cores = if ($primaryCpu.NumberOfCores) { $primaryCpu.NumberOfCores } else { 0 }
        $logical = if ($primaryCpu.NumberOfLogicalProcessors) { $primaryCpu.NumberOfLogicalProcessors } else { 0 }
        $clockMhz = if ($primaryCpu.MaxClockSpeed) { $primaryCpu.MaxClockSpeed } else { 0 }
        $clockGhz = if ($clockMhz -gt 0) { [math]::Round($clockMhz / 1000, 2) } else { 0 }

        # Consultar Frecuencia Máxima desde registro HKLM o WMI
        $maxMhz = $clockMhz
        try {
            $regProc = Get-ItemProperty -Path "HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0" -ErrorAction SilentlyContinue
            if ($regProc -and $regProc.'~MHz' -gt $maxMhz) {
                $maxMhz = [int]$regProc.'~MHz'
            }
        } catch {}

        $maxGhz = if ($maxMhz -gt 0) { [math]::Round($maxMhz / 1000, 2) } else { 0 }

        return [PSCustomObject]@{
            Modelo           = if ($primaryCpu.Name) { $primaryCpu.Name.Trim() } else { "Desconocido" }
            NucleosFisicos   = $cores
            HilosLogicos     = $logical
            FrecuenciaBase   = "$clockGhz GHz ($clockMhz MHz)"
            FrecuenciaMaxima = "$maxGhz GHz ($maxMhz MHz)"
            EstadoLectura    = "OK"
            MensajeError     = $null
        }
    } catch {
        return [PSCustomObject]@{
            Modelo           = "Error al consultar CPU"
            NucleosFisicos   = 0
            HilosLogicos     = 0
            FrecuenciaBase   = "N/A"
            FrecuenciaMaxima = "N/A"
            EstadoLectura    = "ERROR"
            MensajeError     = $_.Exception.Message
        }
    }
}

function Get-LaptopMemoryInfo {
    <#
    .SYNOPSIS
        Obtiene detalles de los módulos y bancos de memoria RAM.
    .DESCRIPTION
        Recopila capacidad total, slots totales/usados, velocidad máxima y detalles por módulo.
    .OUTPUTS
        [PSCustomObject] Objeto con la métrica de la memoria RAM.
    #>
    [CmdletBinding()]
    param()

    try {
        $memModules = Get-CimInstance -ClassName Win32_PhysicalMemory -ErrorAction SilentlyContinue
        $memArrays = Get-CimInstance -ClassName Win32_PhysicalMemoryArray -ErrorAction SilentlyContinue

        $totalBytes = 0
        $slotsOccupied = if ($memModules) { @($memModules).Count } else { 0 }
        $totalSlots = $slotsOccupied

        if ($memArrays) {
            $totalSlotsFromArray = 0
            foreach ($arr in $memArrays) {
                if ($arr.MemoryDevices) { $totalSlotsFromArray += [int]$arr.MemoryDevices }
            }
            if ($totalSlotsFromArray -gt $totalSlots) { $totalSlots = $totalSlotsFromArray }
        }

        $formFactorMap = @{
            0 = "Desconocido"; 1 = "Otro"; 8 = "DIMM"; 12 = "SODIMM"; 21 = "BGA (Soldado)"; 27 = "LPDDR";
            28 = "LPDDR2"; 29 = "LPDDR3"; 30 = "LPDDR4"; 31 = "LPDDR5"
        }

        $moduleList = @()
        $maxSpeed = 0
        $mainFormFactor = "SODIMM"

        if ($memModules) {
            foreach ($mod in $memModules) {
                $bytes = if ($mod.Capacity) { [int64]$mod.Capacity } else { 0 }
                $totalBytes += $bytes
                $capGB = [math]::Round($bytes / 1GB, 2)
                $speed = if ($mod.Speed) { [int]$mod.Speed } else { 0 }
                if ($speed -gt $maxSpeed) { $maxSpeed = $speed }

                $ff = if ($mod.FormFactor -and $formFactorMap.ContainsKey([int]$mod.FormFactor)) {
                    $formFactorMap[[int]$mod.FormFactor]
                } else { "SODIMM / Integrado" }
                $mainFormFactor = $ff

                $bankLabel = if ($mod.DeviceLocator) { $mod.DeviceLocator.Trim() } else { "Slot" }
                $mfg = if ($mod.Manufacturer) { $mod.Manufacturer.Trim() } else { "Generico" }
                $part = if ($mod.PartNumber) { $mod.PartNumber.Trim() } else { "N/A" }

                $moduleList += [PSCustomObject]@{
                    Ubicacion   = $bankLabel
                    CapacidadGB = $capGB
                    Fabricante  = $mfg
                    NumeroParte = $part
                    Velocidad   = "$speed MHz"
                    FormFactor  = $ff
                }
            }
        }

        $totalGB = [math]::Round($totalBytes / 1GB, 2)

        return [PSCustomObject]@{
            MemoriaTotalGB = $totalGB
            SlotsOcupados  = $slotsOccupied
            SlotsTotales   = $totalSlots
            VelocidadMHz   = if ($maxSpeed -gt 0) { "$maxSpeed MHz" } else { "N/A" }
            FormFactor     = $mainFormFactor
            Modulos        = $moduleList
            EstadoLectura  = "OK"
            MensajeError   = $null
        }
    } catch {
        return [PSCustomObject]@{
            MemoriaTotalGB = 0
            SlotsOcupados  = 0
            SlotsTotales   = 0
            VelocidadMHz   = "N/A"
            FormFactor     = "N/A"
            Modulos        = @()
            EstadoLectura  = "ERROR"
            MensajeError   = $_.Exception.Message
        }
    }
}

function Get-LaptopMotherboardInfo {
    <#
    .SYNOPSIS
        Obtiene información de la tarjeta madre / placa base.
    .DESCRIPTION
        Consulta Win32_BaseBoard para obtener fabricante, modelo del producto y número de serie.
    .OUTPUTS
        [PSCustomObject] Objeto con la información de la placa base.
    #>
    [CmdletBinding()]
    param()

    try {
        $board = Get-CimInstance -ClassName Win32_BaseBoard -ErrorAction Stop
        $primaryBoard = $board[0]

        return [PSCustomObject]@{
            Fabricante  = if ($primaryBoard.Manufacturer) { $primaryBoard.Manufacturer.Trim() } else { "N/A" }
            Producto    = if ($primaryBoard.Product) { $primaryBoard.Product.Trim() } else { "N/A" }
            NumeroSerie = if ($primaryBoard.SerialNumber) { $primaryBoard.SerialNumber.Trim() } else { "N/A" }
            EstadoLectura = "OK"
            MensajeError  = $null
        }
    } catch {
        return [PSCustomObject]@{
            Fabricante  = "N/A"
            Producto    = "N/A"
            NumeroSerie = "N/A"
            EstadoLectura = "ERROR"
            MensajeError  = $_.Exception.Message
        }
    }
}

function Get-LaptopHardwareInfo {
    <#
    .SYNOPSIS
        Consolida la información de CPU, Memoria RAM y Placa Base.
    .OUTPUTS
        [PSCustomObject] Objeto maestro con el resumen de hardware.
    #>
    [CmdletBinding()]
    param()

    try {
        $cpu = Get-LaptopProcessorInfo
        $ram = Get-LaptopMemoryInfo
        $board = Get-LaptopMotherboardInfo

        return [PSCustomObject]@{
            Procesador = $cpu
            MemoriaRAM = $ram
            PlacaBase  = $board
            EstadoLectura = "OK"
        }
    } catch {
        return [PSCustomObject]@{
            Procesador = $null
            MemoriaRAM = $null
            PlacaBase  = $null
            EstadoLectura = "ERROR"
            MensajeError  = $_.Exception.Message
        }
    }
}
