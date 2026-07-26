@echo off
:: ==============================================================================
:: LAPTOP-REPORT v1.0 - UNICO EJECUTABLE DE AUDITORIA DE LAPTOPS
:: ==============================================================================
:: Muestra el proceso de inspeccion en la consola y se cierra automaticamente
:: al momento en que el informe TXT se abre en el Bloc de Notas.
:: ==============================================================================

title Laptop-Report v1.0 - Inspeccion Tecnica
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0core\Laptop-Report.ps1" -ShowReport
exit
