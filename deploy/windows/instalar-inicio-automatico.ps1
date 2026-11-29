# Mirador La Capilla · deja el servidor listo para el día a día en el PC de caja.
#   1. Crea una tarea programada que arranca el servidor (oculto) al iniciar sesión en Windows.
#   2. Crea el acceso directo «Mirador La Capilla» (escritorio y menú Inicio) que abre la app en su propia ventana.
#   3. Arranca el servidor ahora mismo.
# Uso (una sola vez, en PowerShell, desde la carpeta del proyecto):
#   powershell -ExecutionPolicy Bypass -File deploy\windows\instalar-inicio-automatico.ps1
# Para quitarlo: deploy\windows\desinstalar-inicio-automatico.ps1

$ErrorActionPreference = 'Stop'
$taskName = 'Mirador La Capilla - Servidor'
# wscript + iniciar-oculto.vbs: el servidor arranca sin ninguna ventana. Con powershell -WindowStyle Hidden,
# Windows 11 puede abrir una ventana de Terminal visible, y al cerrarla se apaga el servidor.
$launcher = Join-Path $PSScriptRoot 'iniciar-oculto.vbs'
$port = if ($env:PORT) { [int]$env:PORT } else { 3000 }

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
  throw 'No se encontró Node.js. Instala Node 20 o superior desde https://nodejs.org y vuelve a ejecutar este script.'
}

# 1. Tarea al iniciar sesión, sin ninguna ventana, que se reintenta si el servidor se cae.
$action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument "//B //NoLogo `"$launcher`""
$trigger = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable `
  -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit ([TimeSpan]::Zero)
Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings `
  -Description 'Servidor local del POS (API, versión web y tiempo real) en el puerto 3000.' -Force | Out-Null
Write-Host "Tarea programada creada: $taskName"

# 2. Accesos directos (escritorio y menú Inicio) que abren la app como un programa:
#    Edge en modo aplicación, en su propia ventana, sin pestañas ni barra de direcciones.
$url = "http://localhost:$port/"
$edge = @(
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

# Icono: el de la app (app\assets\images\icon.png) convertido a .ico.
$iconDir = Join-Path $env:LOCALAPPDATA 'MiradorLaCapilla'
New-Item -ItemType Directory -Force -Path $iconDir | Out-Null
$ico = Join-Path $iconDir 'mirador.ico'
try {
  Add-Type -AssemblyName System.Drawing
  $src = [System.Drawing.Image]::FromFile((Resolve-Path (Join-Path $PSScriptRoot '..\..\app\assets\images\icon.png')))
  $bmp = New-Object System.Drawing.Bitmap 256, 256
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = 'HighQualityBicubic'
  $g.DrawImage($src, 0, 0, 256, 256)
  $ms = New-Object System.IO.MemoryStream
  $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
  $png = $ms.ToArray()
  $g.Dispose(); $bmp.Dispose(); $src.Dispose()
  $fs = [System.IO.File]::Create($ico)
  $w = New-Object System.IO.BinaryWriter $fs
  $w.Write([UInt16]0); $w.Write([UInt16]1); $w.Write([UInt16]1)
  $w.Write([byte]0); $w.Write([byte]0); $w.Write([byte]0); $w.Write([byte]0)
  $w.Write([UInt16]1); $w.Write([UInt16]32); $w.Write([UInt32]$png.Length); $w.Write([UInt32]22)
  $w.Write($png); $w.Close()
} catch {
  $ico = $null
  Write-Host 'No se pudo crear el icono; el acceso directo usa el de Edge.'
}

$shell = New-Object -ComObject WScript.Shell
$programs = Join-Path ([Environment]::GetFolderPath('Programs')) 'Mirador La Capilla.lnk'
$desktopLnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Mirador La Capilla.lnk'
foreach ($path in @($desktopLnk, $programs)) {
  $lnk = $shell.CreateShortcut($path)
  if ($edge) {
    $lnk.TargetPath = $edge
    $lnk.Arguments = "--app=$url"
    if ($ico) { $lnk.IconLocation = "$ico,0" }
  } else {
    # Sin Edge, abre el navegador predeterminado.
    $lnk.TargetPath = $url
  }
  $lnk.Description = 'Mirador La Capilla · POS'
  $lnk.Save()
  Write-Host "Acceso directo creado: $path"
}
# El acceso directo anterior (.url) se reemplaza por el nuevo.
Remove-Item (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Mirador La Capilla.url') -ErrorAction SilentlyContinue

# 3. Arrancar ya, sin esperar al próximo inicio de sesión.
Start-ScheduledTask -TaskName $taskName
Write-Host "Servidor iniciado. Abre «Mirador La Capilla» desde el escritorio o el menú Inicio ($url)."
Write-Host 'Los celulares se conectan a la IP de este PC en el puerto 3000 (la ves en Ajustes > Conexión o en logs\).'
