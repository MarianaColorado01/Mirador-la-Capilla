# Mirador La Capilla · deja el servidor listo para el día a día en el PC de caja.
#   1. Crea una tarea programada que arranca el servidor (oculto) al iniciar sesión en Windows.
#   2. Crea un acceso directo «Mirador La Capilla» en el escritorio que abre la versión web.
#   3. Arranca el servidor ahora mismo.
# Uso (una sola vez, en PowerShell, desde la carpeta del proyecto):
#   powershell -ExecutionPolicy Bypass -File deploy\windows\instalar-inicio-automatico.ps1
# Para quitarlo: deploy\windows\desinstalar-inicio-automatico.ps1

$ErrorActionPreference = 'Stop'
$taskName = 'Mirador La Capilla - Servidor'
$starter = Join-Path $PSScriptRoot 'iniciar-servidor.ps1'
$port = if ($env:PORT) { [int]$env:PORT } else { 3000 }

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
  throw 'No se encontró Node.js. Instala Node 20 o superior desde https://nodejs.org y vuelve a ejecutar este script.'
}

# 1. Tarea al iniciar sesión, sin ventana, que se reintenta si el servidor se cae.
$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$starter`""
$trigger = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable `
  -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit ([TimeSpan]::Zero)
Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings `
  -Description 'Servidor local del POS (API, versión web y tiempo real) en el puerto 3000.' -Force | Out-Null
Write-Host "Tarea programada creada: $taskName"

# 2. Acceso directo en el escritorio a la versión web.
$desktop = [Environment]::GetFolderPath('Desktop')
$shortcut = Join-Path $desktop 'Mirador La Capilla.url'
Set-Content -Path $shortcut -Value "[InternetShortcut]`r`nURL=http://localhost:$port/`r`n" -Encoding ASCII
Write-Host "Acceso directo creado: $shortcut"

# 3. Arrancar ya, sin esperar al próximo inicio de sesión.
Start-ScheduledTask -TaskName $taskName
Write-Host "Servidor iniciado. Abre http://localhost:$port en el navegador de este PC."
Write-Host 'Los celulares se conectan a la IP de este PC en el puerto 3000 (la ves en Ajustes > Conexión o en logs\).'
