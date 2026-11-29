# Mirador La Capilla · arma el paquete de entrega para el local (un .zip listo para copiar a una USB).
#   powershell -ExecutionPolicy Bypass -File deploy\crear-paquete.ps1
# Antes: compila la versión web (npm run build:web) y el APK (deploy\android\compilar-apk.ps1).
# Resultado: entregas\MiradorLaCapilla-entrega-AAAA-MM-DD.zip con:
#   INSTALAR.cmd                         doble clic en el PC de caja del local
#   LEEME - Guia de instalacion.txt      la guía paso a paso
#   App para celulares\MiradorLaCapilla.apk
#   el servidor, la versión web ya compilada y los scripts de Windows
# No incluye la base de datos, las copias, los registros ni documentos del proyecto.

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $repo

$apk = Join-Path $repo 'deploy\android\MiradorLaCapilla.apk'
$dist = Join-Path $repo 'app\dist\index.html'
if (-not (Test-Path $dist)) { throw 'Falta la versión web: ejecuta primero «npm run build:web».' }
if (-not (Test-Path $apk)) { throw 'Falta el APK: ejecuta primero deploy\android\compilar-apk.ps1.' }

$name = 'MiradorLaCapilla-entrega-{0}' -f (Get-Date -Format 'yyyy-MM-dd')
$out = Join-Path $repo 'entregas'
# Se arma en una carpeta de ruta corta: la versión web tiene rutas muy largas y Windows no copia
# rutas de más de 260 caracteres con Copy-Item ni Compress-Archive.
$stage = Join-Path $env:TEMP "mlc-entrega\$name"
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stage | Out-Null

function Copy-Into([string]$relative) {
  $target = Join-Path $stage $relative
  New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
  Copy-Item (Join-Path $repo $relative) $target -Force
}

# Archivos del proyecto que están en git (o nuevos sin ignorar) de server/, shared/ y los scripts de Windows.
$files = git ls-files -co --exclude-standard -- package.json package-lock.json app/package.json shared server deploy/windows
if ($LASTEXITCODE -ne 0) { throw 'No se pudo listar los archivos con git.' }
foreach ($f in $files) { Copy-Into ($f -replace '/', '\') }

# Versión web ya compilada (así el PC del local no necesita Expo), comprimida en app\web.zip.
# Sus rutas internas llegan a ~155 caracteres: sueltas en el .zip, el Explorador de Windows se las
# salta en silencio si se extrae en una carpeta profunda (Descargas\…) y la app queda sin estilos ni
# iconos. El instalador la descomprime en C:\MiradorLaCapilla, donde las rutas son cortas.
$webTmp = Join-Path $env:TEMP 'mlc-web'
if (Test-Path $webTmp) { Remove-Item $webTmp -Recurse -Force }
robocopy (Join-Path $repo 'app\dist') $webTmp /E /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw 'Falló la copia de app\dist.' }
$webItems = (Get-ChildItem $webTmp).Name
tar.exe -a -c -f (Join-Path $stage 'app\web.zip') -C $webTmp @webItems
if ($LASTEXITCODE -ne 0) { throw 'No se pudo comprimir la versión web.' }
Remove-Item $webTmp -Recurse -Force

# APK y guía
New-Item -ItemType Directory -Force -Path (Join-Path $stage 'App para celulares') | Out-Null
Copy-Item $apk (Join-Path $stage 'App para celulares\MiradorLaCapilla.apk')
Copy-Item (Join-Path $repo 'documentacion\guia-instalacion.md') (Join-Path $stage 'LEEME - Guia de instalacion.txt')

# Lanzador de doble clic: pide permisos de administrador (para el firewall) y ejecuta el instalador.
$cmd = @'
@echo off
title Mirador La Capilla - Instalacion
cd /d "%~dp0"
net session >nul 2>&1
if %errorlevel% neq 0 (
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy\windows\instalar-en-el-local.ps1"
echo.
pause
'@
[System.IO.File]::WriteAllText((Join-Path $stage 'INSTALAR.cmd'), ($cmd -replace "`r?`n", "`r`n"), (New-Object System.Text.ASCIIEncoding))

New-Item -ItemType Directory -Force -Path $out | Out-Null
$diag = @'
@echo off
title Mirador La Capilla - Diagnostico
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy\windows\diagnostico.ps1"
echo.
pause
'@
[System.IO.File]::WriteAllText((Join-Path $stage 'DIAGNOSTICO.cmd'), ($diag -replace "`r?`n", "`r`n"), (New-Object System.Text.ASCIIEncoding))

$zip = Join-Path $out "$name.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
# tar de Windows (bsdtar) crea el .zip y, a diferencia de Compress-Archive, acepta rutas largas.
$items = (Get-ChildItem $stage).Name
tar.exe -a -c -f $zip -C $stage @items
if ($LASTEXITCODE -ne 0) { throw 'No se pudo crear el .zip.' }
$size = '{0:N1} MB' -f ((Get-Item $zip).Length / 1MB)
Write-Host "Paquete listo: $zip ($size)"
Write-Host "Carpeta sin comprimir: $stage"
