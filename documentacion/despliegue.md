# Despliegue en Mirador La Capilla

El sistema funciona **sin internet**, en la red Wi-Fi del local. El PC de caja hace de servidor, y los demás equipos se conectan a él:

```
                ┌──────────────── PC de caja (Windows) ─────────────────┐
celulares  ──►  │  servidor :3000  →  API + Socket.IO + versión web     │
(APK Android)   │  SQLite (server/data) · copias diarias (server/backups)│
                └───────────────────────────────────────────────────────┘
navegador del PC  ──►  http://localhost:3000
otro PC del local ──►  http://<IP del PC de caja>:3000
```

Hay tres formas de usar la app y todas hablan con el mismo servidor:

| Dónde | Cómo se abre | Para quién |
|---|---|---|
| PC de caja (el mismo servidor) | Programa «Mirador La Capilla» en el escritorio o el menú Inicio: abre en su propia ventana, sin pestañas ni barra de direcciones | Caja y dueño |
| Otro PC o tablet del local | `http://<IP del PC de caja>:3000` en el navegador | Barra (pantalla de comandas), dueño |
| Celulares | App instalada (APK) | Meseros, barra, operador todo en uno |
| iPhone (o tablet) | Safari en `http://<IP del PC de caja>:3000` › Compartir › «Agregar a pantalla de inicio» | Meseros, barra, caja |

En pantallas anchas (desde 1024 px) el menú lateral queda fijo y el contenido se centra. En el celular la app se ve igual que siempre.

## 0. Entrega al local (paquete listo para instalar)

Para instalar en el PC del local sin clonar el repositorio ni compilar nada allá:

1. En el PC de desarrollo: `npm run build:web` y `deploy\android\compilar-apk.ps1`.
2. Arma el paquete: `powershell -ExecutionPolicy Bypass -File deploy\crear-paquete.ps1`. Queda en `entregas\MiradorLaCapilla-entrega-AAAA-MM-DD.zip` con el servidor, la versión web ya compilada, el APK, `INSTALAR.cmd` y la guía.
3. En el local se sigue [guia-instalacion.md](guia-instalacion.md): extraer en `C:\MiradorLaCapilla` y doble clic en `INSTALAR.cmd`. El instalador crea la **base limpia** (solo el dueño, con el PIN que se escriba ahí), carga el **menú real** (`server/src/db/menu.ts`), abre el puerto 3000 en el firewall para redes privadas y deja el arranque automático y el programa en el escritorio.

La base limpia también se puede crear a mano: `npm run db:limpia -- --pin 4821 --nombre "Dueño"`. Nunca toca una base que ya tenga usuarios. El menú se carga con `npm run db:menu` (38 productos; preparados con 999 disponibles, embotellados en 0 y costo provisional del 40 % del precio). Solo carga en una base sin productos.

## 1. Preparar el PC de caja (una sola vez)

1. Instala **Node.js 20 o superior** (LTS) desde https://nodejs.org.
2. Copia el proyecto al PC, ya sea clonando el repositorio o copiando la carpeta, y en la raíz ejecuta:

```bash
npm install
```

```bash
npm run build:web
```

`build:web` genera la versión web en `app/dist`. Repítelo cada vez que cambie el código de la app.

3. Prueba que todo arranca:

```bash
npm run start:prod
```

La consola muestra la IP para los celulares y la dirección de la versión web. Abre `http://localhost:3000`: debe salir el login. Cierra con `Ctrl+C`.

4. Deja el servidor arrancando solo con Windows. En PowerShell, desde la raíz del proyecto:

```powershell
powershell -ExecutionPolicy Bypass -File deploy\windows\instalar-inicio-automatico.ps1
```

Este script hace tres cosas:
- Crea la tarea programada **«Mirador La Capilla - Servidor»**, que arranca el servidor oculto al iniciar sesión y lo reintenta si se cae.
- Crea el programa **«Mirador La Capilla»** en el escritorio y en el menú Inicio (con el icono de la app). Abre la app con Microsoft Edge en modo aplicación: una ventana propia, como un programa instalado. Se puede anclar a la barra de tareas con clic derecho › *Anclar a la barra de tareas*.
- Arranca el servidor de una vez.

El registro queda en `logs\servidor-AAAA-MM-DD.log`. Para quitarlo todo, usa `deploy\windows\desinstalar-inicio-automatico.ps1`; no borra la base ni las copias.

5. Firewall de Windows: la primera vez que Node escucha en la red, Windows pregunta si lo permite. Acepta para **redes privadas**. Si el Wi-Fi del local quedó marcado como «Público», márcalo como «Privado» en *Configuración › Red › Wi-Fi*.

6. Recomendado: en el router, reserva una IP fija para el PC de caja (reserva DHCP). Así la dirección que guardan los celulares no cambia.

## 2. Instalar la app en los celulares (APK)

En las pruebas se usó Expo Go. Para el uso diario se instala un APK propio, que no depende de Expo Go ni de Metro.

La configuración ya está lista:
- `app/eas.json` define el perfil `preview`, que genera un APK instalable.
- `app.json` permite HTTP dentro de la red local (`usesCleartextTraffic`), porque el servidor del local no tiene HTTPS. Sin esto, el APK no podría conectarse al PC de caja.

### Opción A · EAS Build (en la nube, no requiere Android Studio)

Necesitas una cuenta gratuita de Expo (https://expo.dev). Desde la carpeta `app`:

```bash
npx eas-cli@latest login
```

```bash
npx eas-cli@latest build -p android --profile preview
```

La primera vez pregunta si crea el proyecto en Expo y si genera la llave de firma: responde que sí a ambas. Al terminar entrega un enlace y un QR para descargar el `.apk`.

### Opción B · Compilar en el PC (requiere Android Studio y JDK 17)

Desde la raíz del proyecto, en PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File deploy\android\compilar-apk.ps1
```

El script genera la carpeta `android/` (no se sube al repositorio), compila con Gradle y deja el APK en `deploy\android\MiradorLaCapilla.apk`. La primera vez tarda varios minutos porque Gradle descarga sus dependencias. Ese APK va firmado con la llave de depuración: sirve para instalarlo directo en los celulares del local, no para publicarlo en Google Play.

Para pasarlo al celular: conéctalo por USB y cópialo a *Descargas*, o envíalo por WhatsApp o correo a ese mismo celular.

### En cada celular

1. Descarga el APK y permite «instalar apps de origen desconocido» cuando lo pida.
2. Abre **Mirador La Capilla**. En la pantalla de conexión escribe la IP del PC de caja y el puerto `3000`, o escanea el QR que imprime el servidor.
3. Prueba y guarda. La dirección queda guardada en el celular.

## 3. Actualizar a una versión nueva

1. En el PC de caja, trae los cambios con `git pull` o copia la carpeta nueva.
2. Ejecuta `npm install` y luego `npm run build:web`.
3. Reinicia el servidor: cierra sesión de Windows y vuelve a entrar, o ejecuta `Stop-ScheduledTask` y luego `Start-ScheduledTask` con la tarea «Mirador La Capilla - Servidor».
4. Si cambió la app móvil, genera un APK nuevo. Antes, sube `android.versionCode` en `app.json`.

La base de datos (`server/data`) y las copias (`server/backups`) no se tocan al actualizar. Antes de una actualización grande, haz una copia desde **Respaldos › Hacer copia ahora**.

## 4. Diferencias de la versión web

| Función | Celular | PC (navegador) |
|---|---|---|
| Confirmaciones (abrir mesa, anular, etc.) | Diálogo de Android | Diálogo del navegador |
| Factura en PDF | Compartir PDF | «Imprimir o guardar PDF» (diálogo de impresión) |
| Exportar respaldo | Compartir el `.db` | Se descarga a la carpeta Descargas |
| Mapa | WebView | iframe con el mismo Leaflet; necesita internet para las teselas |
| Ubicación | GPS del celular | Ubicación del navegador (pide permiso arriba a la izquierda) |
| Conexión al servidor | Se configura en `/setup` | Automática: es la misma dirección desde donde se abrió |

## 5. Comprobaciones rápidas

| Qué revisar | Cómo |
|---|---|
| El servidor está vivo | `http://localhost:3000/health` → `{"ok":true,…}` |
| Información y si hay versión web | `http://localhost:3000/info` → `"web": true` |
| Un celular llega al PC | En el navegador del celular abre `http://<IP>:3000/health` |
| Registro del día | `logs\servidor-AAAA-MM-DD.log` |
| La tarea programada | *Programador de tareas › Biblioteca* → «Mirador La Capilla - Servidor» |
