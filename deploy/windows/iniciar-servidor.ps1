﻿# Mirador La Capilla · arranca el servidor del PC de caja (API + versión web + tiempo real).
# Lo usa la tarea de inicio automático, pero también se puede ejecutar a mano:
#   powershell -ExecutionPolicy Bypass -File deploy\windows\iniciar-servidor.ps1
# El registro queda en logs\servidor-AAAA-MM-DD.log, en la raíz del proyecto (texto UTF-8).

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $repo

$logs = Join-Path $repo 'logs'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
$log = Join-Path $logs ("servidor-{0}.log" -f (Get-Date -Format 'yyyy-MM-dd'))
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Write-Log([string]$text) {
  [System.IO.File]::AppendAllText($log, ("{0} {1}`r`n" -f (Get-Date -Format s), $text), $utf8)
}

# Si ya hay un servidor escuchando en el puerto, no se arranca otro (evita dos bases abiertas).
$port = if ($env:PORT) { [int]$env:PORT } else { 3000 }
if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) {
  Write-Log "El puerto $port ya está en uso: el servidor ya estaba corriendo."
  exit 0
}

# npm se ejecuta con cmd para que su salida llegue al registro tal cual (sin pasar a UTF-16).
# Si falta la versión web, se genera una vez (tarda alrededor de un minuto).
if (-not (Test-Path (Join-Path $repo 'app\dist\index.html'))) {
  Write-Log 'Generando la versión web por primera vez…'
  cmd.exe /d /c "npm run build:web >> `"$log`" 2>&1"
}

# Si el servidor se cae, se vuelve a arrancar solo. Si se cae muchas veces seguidas (algo está mal
# de verdad, p. ej. otra instancia ocupa el puerto), espera más entre intentos para no saturar el registro.
$fails = 0
while ($true) {
  if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) {
    Write-Log "El puerto $port ya está en uso: el servidor ya estaba corriendo."
    exit 0
  }
  Write-Log "Arrancando el servidor en el puerto $port"
  $started = Get-Date
  cmd.exe /d /c "npm run start:prod >> `"$log`" 2>&1"
  Write-Log "El servidor se detuvo (código $LASTEXITCODE). Se vuelve a arrancar."
  # El registro es por día: si cambió la fecha, se escribe en el archivo nuevo.
  $log = Join-Path $logs ("servidor-{0}.log" -f (Get-Date -Format 'yyyy-MM-dd'))
  $fails = if (((Get-Date) - $started).TotalMinutes -lt 1) { $fails + 1 } else { 0 }
  Start-Sleep -Seconds ([Math]::Min(5 + 10 * $fails, 120))
}
