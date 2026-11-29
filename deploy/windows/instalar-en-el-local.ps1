# Mirador La Capilla · instalación completa en el PC de caja del local.
# Se ejecuta con doble clic en INSTALAR.cmd (en la carpeta del paquete de entrega). Hace todo:
#   1. Revisa que esté Node.js (si falta, ofrece instalarlo con winget).
#   2. Instala las dependencias del servidor (necesita internet solo esta vez).
#   3. Crea la base de datos limpia con el perfil del dueño y el PIN que se escriba aquí.
#   4. Abre el puerto 3000 en el firewall para la red privada (si se ejecuta como administrador).
#   5. Deja el servidor arrancando solo con Windows y crea el programa «Mirador La Capilla».
# Se puede volver a ejecutar sin perder datos: si la base ya existe, no la toca.

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $repo
$port = 3000

function Write-Step([string]$text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Yellow }
function Test-Admin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  return (New-Object Security.Principal.WindowsPrincipal $id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

Write-Host 'Mirador La Capilla · instalación del PC de caja' -ForegroundColor Cyan
Write-Host "Carpeta: $repo"
if (-not (Test-Path (Join-Path $repo 'app\dist\index.html'))) {
  throw 'No se encuentra la versión web. Extrae el .zip completo en una carpeta corta, por ejemplo C:\MiradorLaCapilla, y vuelve a abrir INSTALAR.cmd.'
}
if ($repo.Length -gt 60) {
  Write-Host "Aviso: la carpeta tiene una ruta larga. Si algo falla, extrae el paquete en C:\MiradorLaCapilla." -ForegroundColor DarkYellow
}

# 1. Node.js 20.19 o superior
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

# 2. Dependencias (solo servidor y shared: la versión web ya viene compilada en app\dist)
Write-Step 'Instalando dependencias del servidor (necesita internet, tarda unos minutos)'
if (-not (Test-Path (Join-Path $repo 'app\dist\index.html'))) {
  throw 'Falta app\dist (la versión web). Usa el paquete de entrega completo.'
}
cmd.exe /d /c "cd /d `"$repo`" && npm ci --workspace=@mirador/server --workspace=@mirador/shared --no-audit --no-fund"
if ($LASTEXITCODE -ne 0) { throw 'Falló la instalación de dependencias. Revisa la conexión a internet y vuelve a intentarlo.' }

# 3. Base de datos limpia con el dueño
Write-Step 'Base de datos'
$db = Join-Path $repo 'server\data\mirador.db'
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
  cmd.exe /d /c "cd /d `"$repo`" && npm run db:limpia"
  $code = $LASTEXITCODE
  Remove-Item Env:MIRADOR_DUENO_PIN, Env:MIRADOR_DUENO_NOMBRE -ErrorAction SilentlyContinue
  if ($code -ne 0) { throw 'No se pudo crear la base de datos.' }

  # Menú real de La Capilla: 38 productos en 7 categorías (server\src\db\menu.ts).
  # Preparados con 999 disponibles; cervezas y bebidas embotelladas en 0 hasta cargar el conteo real.
  Write-Host 'Cargando el menú de La Capilla…'
  cmd.exe /d /c "cd /d `"$repo`" && npm run db:menu"
  if ($LASTEXITCODE -ne 0) { Write-Host 'No se pudo cargar el menú; el dueño puede crear los productos desde la app.' -ForegroundColor DarkYellow }
}

# 4. Firewall: permitir que los celulares lleguen al puerto 3000 en la red privada
Write-Step 'Firewall de Windows'
$ruleName = 'Mirador La Capilla (puerto 3000)'
if (Test-Admin) {
  if (-not (Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Protocol TCP -LocalPort $port -Action Allow -Profile Private | Out-Null
  }
  Write-Host "Regla creada: $ruleName (solo redes privadas)."
} else {
  Write-Host 'No se ejecutó como administrador: cuando Windows pregunte si Node.js puede usar la red, marca «Redes privadas» y acepta.'
}

# 5. Arranque automático, accesos directos y arranque ahora
Write-Step 'Arranque automático y programa «Mirador La Capilla»'
& (Join-Path $PSScriptRoot 'instalar-inicio-automatico.ps1')

# Resumen
$ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
  Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' -and $_.InterfaceAlias -notmatch 'vEthernet|WSL|VirtualBox|VMware|Loopback' } |
  Select-Object -ExpandProperty IPAddress
Write-Host ''
Write-Host 'Instalación terminada.' -ForegroundColor Green
Write-Host '· En este PC: abre «Mirador La Capilla» desde el escritorio o el menú Inicio.'
Write-Host '· En los celulares: instala el APK y en «Conecta con el PC de caja» escribe:'
foreach ($ip in $ips) { Write-Host "    IP $ip   puerto $port" -ForegroundColor Cyan }
Write-Host '· Recomendado: en el router, reserva esa IP para este PC para que no cambie.'
