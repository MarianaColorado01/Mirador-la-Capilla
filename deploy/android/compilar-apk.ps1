# Mirador La Capilla · compila el APK de Android en este PC (sin cuenta de Expo).
# Requiere Android SDK (Android Studio) y JDK 17. La primera vez tarda bastante:
# Gradle descarga sus dependencias y, si faltan, el NDK y CMake.
#   powershell -ExecutionPolicy Bypass -File deploy\android\compilar-apk.ps1
# Compila en una copia en C:\mlc (ruta corta). Resultado: deploy\android\MiradorLaCapilla.apk (firmado con la llave de depuración, para pruebas e instalación directa).

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$app = Join-Path $repo 'app'

if (-not $env:ANDROID_HOME) { $env:ANDROID_HOME = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
if (-not (Test-Path $env:ANDROID_HOME)) { throw "No se encontró el Android SDK en $env:ANDROID_HOME. Instala Android Studio." }
$jdk = Get-ChildItem 'C:\Program Files\Eclipse Adoptium' -Directory -Filter 'jdk-17*' -ErrorAction SilentlyContinue | Select-Object -First 1
if ($jdk) { $env:JAVA_HOME = $jdk.FullName }
Write-Host "ANDROID_HOME=$env:ANDROID_HOME"
Write-Host "JAVA_HOME=$env:JAVA_HOME"

# La carpeta del proyecto tiene una ruta larga: CMake/Ninja fallan con rutas de más de 250
# caracteres al compilar los módulos nativos, y una unidad virtual (subst) o un enlace no sirven
# porque Node resuelve la ruta real. Por eso se compila en una copia en una carpeta corta (C:\mlc).
# La copia conserva node_modules y android/ entre compilaciones, así la siguiente es más rápida.
$build = if ($env:MIRADOR_APK_DIR) { $env:MIRADOR_APK_DIR } else { 'C:\mlc' }
Write-Host "Copiando el código a $build"
robocopy $repo $build /MIR /NFL /NDL /NJH /NJS /NP `
  /XD node_modules .git .expo dist android entregas logs data backups documentacion `
  /XF *.apk *.log .env.local | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Falló la copia a $build" }

Write-Host 'Instalando dependencias en la copia'
cmd.exe /d /c "cd /d `"$build`" && npm install --no-audit --no-fund"
if ($LASTEXITCODE -ne 0) { throw 'Falló npm install en la copia' }

$app = Join-Path $build 'app'
# Genera la carpeta android/ desde app.json. cmd hereda la carpeta del proceso: se pasa con cd /d.
cmd.exe /d /c "cd /d `"$app`" && npx expo prebuild --platform android --no-install"
if ($LASTEXITCODE -ne 0) { throw 'Falló expo prebuild' }

# Solo ARM (todos los celulares reales); x86 es para emuladores. Compila mucho más rápido.
cmd.exe /d /c "cd /d `"$app\android`" && .\gradlew.bat assembleRelease --no-daemon -PreactNativeArchitectures=arm64-v8a,armeabi-v7a"
if ($LASTEXITCODE -ne 0) { throw 'Falló la compilación de Gradle' }

$apk = Join-Path $app 'android\app\build\outputs\apk\release\app-release.apk'
$out = Join-Path $PSScriptRoot 'MiradorLaCapilla.apk'
Copy-Item $apk $out -Force
Write-Host ("APK listo: {0} ({1:N1} MB)" -f $out, ((Get-Item $out).Length / 1MB))
