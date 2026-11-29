# Mirador La Capilla · instalación completa en el PC de caja del local.
# Se ejecuta con doble clic en INSTALAR.cmd (en la carpeta del paquete de entrega). Hace todo:
#   1. Copia el sistema a C:\MiradorLaCapilla y descomprime ahí la versión web (rutas cortas).
#      Si había una instalación en otra carpeta (p. ej. Descargas), trae su base de datos.
#   2. Revisa que esté Node.js (si falta, ofrece instalarlo con winget).
#   3. Instala las dependencias del servidor (necesita internet solo esta vez).
#   4. Si no hay base, crea la base limpia con el dueño y carga el menú de La Capilla.
#   5. Abre el puerto 3000 en el firewall solo para equipos de la red local.
#   6. Deja el servidor arrancando solo con Windows y crea el programa «Mirador La Capilla».
# Se puede volver a ejecutar sin perder datos: si la base ya existe, no la toca.

$ErrorActionPreference = 'Stop'
$source = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$target = 'C:\MiradorLaCapilla'
$port = 3000
$taskName = 'Mirador La Capilla - Servidor'

function Write-Step([string]$text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Yellow }
function Test-Admin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  return (New-Object Security.Principal.WindowsPrincipal $id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
function Stop-MiradorServer {
  Stop-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='wscript.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'iniciar-servidor\.ps1|iniciar-oculto\.vbs' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
  Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue |
    ForEach-Object { Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Seconds 2
}

Write-Host 'Mirador La Capilla · instalación del PC de caja' -ForegroundColor Cyan
Write-Host "Paquete: $source"
Write-Host "Destino: $target"
if (-not (Test-Admin)) { throw 'Ejecuta INSTALAR.cmd y acepta el permiso de administrador.' }

# Instalación anterior: la carpeta a la que apunta la tarea programada, si existe.
$previous = $null
$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($task -and $task.Actions[0].Arguments -match '"([^"]+\\deploy\\windows)\\') {
  $previous = (Split-Path (Split-Path $Matches[1]))
  Write-Host "Instalación anterior: $previous"
}

# 1. Copiar a C:\MiradorLaCapilla y descomprimir la versión web
Write-Step 'Copiando el sistema a C:\MiradorLaCapilla'
Stop-MiradorServer
New-Item -ItemType Directory -Force -Path $target | Out-Null
if ($source -ne $target) {
  # robocopy maneja rutas largas. No toca datos, copias ni registros que ya estén en el destino.
  robocopy $source $target /E /NFL /NDL /NJH /NJS /NP /XD "$source\node_modules" "$source\server\data" "$source\server\backups" "$source\logs" | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "No se pudo copiar el sistema a $target." }
}
# La versión web viaja comprimida (app\web.zip): sus rutas internas son largas y Windows se salta
# en silencio archivos de más de 260 caracteres al extraer en carpetas profundas (sin estilos ni iconos).
$webZip = Join-Path $target 'app\web.zip'
$dist = Join-Path $target 'app\dist'
if (Test-Path $webZip) {
  if (Test-Path $dist) { Remove-Item $dist -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $dist | Out-Null
  tar.exe -x -f $webZip -C $dist
  if ($LASTEXITCODE -ne 0) { throw 'No se pudo descomprimir la versión web (app\web.zip).' }
  $expected = @(tar.exe -t -f $webZip | Where-Object { $_ -notmatch '/$' }).Count
  $got = @(Get-ChildItem $dist -Recurse -File).Count
  if ($got -lt $expected) { throw "La versión web quedó incompleta ($got de $expected archivos)." }
  Write-Host "Versión web lista: $got archivos."
} elseif (-not (Test-Path (Join-Path $dist 'index.html'))) {
  throw 'Falta la versión web (app\web.zip). Usa el paquete de entrega completo.'
}
# El servidor corre con el usuario de Windows (no como administrador): necesita poder escribir la
# base, las copias y los registros dentro de C:\MiradorLaCapilla.
icacls $target /grant '*S-1-5-32-545:(OI)(CI)M' /T /C /Q | Out-Null

# Datos de la instalación anterior (si estaba en otra carpeta y aquí aún no hay base)
$db = Join-Path $target 'server\data\mirador.db'
if ($previous -and $previous -ne $target -and (Test-Path (Join-Path $previous 'server\data\mirador.db')) -and -not (Test-Path $db)) {
  Write-Step "Trayendo la base de datos de $previous"
  robocopy (Join-Path $previous 'server\data') (Join-Path $target 'server\data') /E /NFL /NDL /NJH /NJS /NP | Out-Null
  robocopy (Join-Path $previous 'server\backups') (Join-Path $target 'server\backups') /E /NFL /NDL /NJH /NJS /NP | Out-Null
  Write-Host 'Base de datos copiada. La carpeta anterior se puede borrar cuando confirmes que todo está bien.'
}
Set-Location $target

# 2. Node.js 20.19 o superior
Write-Step 'Revisando Node.js'
function Get-NodeVersion {
  $node = Get-Command node -ErrorAction SilentlyContinue
  if (-not $node) { return $null }
  return [version]((& node --version).TrimStart('v'))
}
$nodeVersion = Get-NodeVersion
if (-not $nodeVersion -or $nodeVersion -lt [version]'20.19.0') {
  Write-Host 'Falta Node.js 20.19 o superior.'
  if (Get-Command winget -ErrorAction SilentlyContinue) {
    $answer = Read-Host '¿Instalarlo ahora con winget? (s/n)'
    if ($answer -match '^[sS]') {
      winget install --id OpenJS.NodeJS.LTS -e --accept-package-agreements --accept-source-agreements
      $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
      $nodeVersion = Get-NodeVersion
    }
  }
  if (-not $nodeVersion -or $nodeVersion -lt [version]'20.19.0') {
    throw 'Instala Node.js LTS desde https://nodejs.org, cierra esta ventana y vuelve a abrir INSTALAR.cmd.'
  }
}
Write-Host "Node.js $nodeVersion"

# 3. Dependencias (solo servidor y shared: la versión web ya viene compilada)
Write-Step 'Instalando dependencias del servidor (necesita internet, tarda unos minutos)'
cmd.exe /d /c "cd /d `"$target`" && npm ci --workspace=@mirador/server --workspace=@mirador/shared --no-audit --no-fund"
if ($LASTEXITCODE -ne 0) { throw 'Falló la instalación de dependencias. Revisa la conexión a internet y vuelve a intentarlo.' }

# 4. Base de datos limpia con el dueño y el menú
Write-Step 'Base de datos'
if (Test-Path $db) {
  Write-Host "Ya existe una base en $db. No se toca."
} else {
  Write-Host 'Se crea la base con un solo perfil, el dueño, y el menú de La Capilla. El dueño crea luego el personal y las mesas.'
  $name = Read-Host 'Nombre del dueño (Enter para «Dueño»)'
  if (-not $name.Trim()) { $name = 'Dueño' }
  while ($true) {
    $pin = Read-Host 'PIN del dueño (4 dígitos)'
    if ($pin -notmatch '^\d{4}$') { Write-Host 'El PIN debe tener exactamente 4 dígitos.'; continue }
    $again = Read-Host 'Repite el PIN'
    if ($pin -ne $again) { Write-Host 'Los PIN no coinciden.'; continue }
    break
  }
  # Se pasa a Node por variables de entorno, no por la línea de comandos.
  $env:MIRADOR_DUENO_NOMBRE = $name
  $env:MIRADOR_DUENO_PIN = $pin
  cmd.exe /d /c "cd /d `"$target`" && npm run db:limpia"
  $code = $LASTEXITCODE
  Remove-Item Env:MIRADOR_DUENO_PIN, Env:MIRADOR_DUENO_NOMBRE -ErrorAction SilentlyContinue
  if ($code -ne 0) { throw 'No se pudo crear la base de datos.' }

  # Menú real de La Capilla: 38 productos en 7 categorías (server\src\db\menu.ts).
  Write-Host 'Cargando el menú de La Capilla…'
  cmd.exe /d /c "cd /d `"$target`" && npm run db:menu"
  if ($LASTEXITCODE -ne 0) { Write-Host 'No se pudo cargar el menú; el dueño puede crear los productos desde la app.' -ForegroundColor DarkYellow }
}
icacls (Join-Path $target 'server') /grant '*S-1-5-32-545:(OI)(CI)M' /T /C /Q | Out-Null

# 5. Firewall: puerto 3000 abierto para equipos de la red local, sea cual sea el tipo de red.
# Windows suele marcar el Wi-Fi como «Pública»; una regla solo para «Privada» deja fuera a los celulares.
# RemoteAddress LocalSubnet: solo responde a equipos de la misma red, nunca desde internet.
Write-Step 'Firewall de Windows'
$ruleName = 'Mirador La Capilla (puerto 3000)'
Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Protocol TCP -LocalPort $port -Action Allow `
  -Profile Domain, Private, Public -RemoteAddress LocalSubnet | Out-Null
Write-Host "Regla creada: $ruleName (cualquier red, solo equipos de la red local)."

# 6. Arranque automático, accesos directos y arranque ahora (desde C:\MiradorLaCapilla)
Write-Step 'Arranque automático y programa «Mirador La Capilla»'
& (Join-Path $target 'deploy\windows\instalar-inicio-automatico.ps1')

# Comprobación final
Write-Step 'Comprobando'
$ok = $false
for ($i = 0; $i -lt 30 -and -not $ok; $i++) {
  Start-Sleep -Seconds 2
  try { $info = Invoke-RestMethod "http://localhost:$port/info" -TimeoutSec 3; $ok = $true } catch { }
}
if (-not $ok) { Write-Host 'El servidor todavía no responde. Revisa la carpeta logs o ejecuta DIAGNOSTICO.cmd.' -ForegroundColor Red }
elseif (-not $info.web) { Write-Host 'El servidor responde pero no encuentra la versión web.' -ForegroundColor Red }
else { Write-Host 'Servidor y versión web funcionando.' -ForegroundColor Green }

$ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
  Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' -and $_.InterfaceAlias -notmatch 'vEthernet|WSL|VirtualBox|VMware|Loopback' } |
  Select-Object -ExpandProperty IPAddress
Write-Host ''
Write-Host 'Instalación terminada en C:\MiradorLaCapilla.' -ForegroundColor Green
Write-Host '· En este PC: abre «Mirador La Capilla» desde el escritorio o el menú Inicio.'
Write-Host '· En los celulares (APK) y iPhone (Safari) usa esta dirección:'
foreach ($ip in $ips) { Write-Host "    http://$($ip):$port" -ForegroundColor Cyan }
Write-Host '· Recomendado: en el router, reserva esa IP para este PC para que no cambie.'
if ($previous -and $previous -ne $target) { Write-Host "· La instalación anterior en $previous ya no se usa: puedes borrarla cuando confirmes que todo está bien." }
