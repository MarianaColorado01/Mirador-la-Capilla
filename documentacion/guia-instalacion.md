MIRADOR LA CAPILLA · BAR POS
GUÍA DE INSTALACIÓN EN EL LOCAL
================================

El sistema funciona sin internet, dentro del Wi-Fi del local:

- El PC de caja guarda todo (ventas, inventario, cuentas) y atiende a los demás equipos.
- En ese mismo PC se usa el programa «Mirador La Capilla».
- Los celulares Android del personal usan la app (APK) y se conectan al PC por el Wi-Fi.
- Los iPhone usan la misma app desde el PC y la agregan a la pantalla de inicio (paso 2B).

Contenido del paquete:

- INSTALAR.cmd: instala todo en el PC de caja (en C:\MiradorLaCapilla).
- DIAGNOSTICO.cmd: revisa que todo funcione y muestra la dirección para los celulares.
- App para celulares\MiradorLaCapilla.apk: la app para los celulares Android.
- LEEME - Guia de instalacion.txt: esta guía.
- El resto de carpetas son del sistema. No hay que abrirlas.


ANTES DE EMPEZAR
----------------

- Un PC con Windows 10 u 11 que se quede en la caja.
- El PC y los celulares conectados al mismo Wi-Fi del local.
- Internet en el PC solo durante la instalación (unos 10 minutos). Después ya no se necesita.
- Celulares Android 7 o superior (con el APK) o iPhone con el sistema actualizado (con Safari).


PASO 1 · INSTALAR EN EL PC DE CAJA
----------------------------------

1. Copia el archivo .zip de la entrega al PC, por ejemplo con una USB.
2. Clic derecho sobre el .zip › «Extraer todo…» › «Extraer». Puede ser en cualquier carpeta,
   por ejemplo Descargas. No lo ejecutes desde dentro del .zip sin extraerlo.
3. Abre la carpeta extraída y haz doble clic en INSTALAR.cmd.
   - Windows pregunta si permites que haga cambios: responde «Sí».
   - Si aparece «Windows protegió su PC»: «Más información» › «Ejecutar de todas formas».
4. Si el PC no tiene Node.js, el instalador ofrece instalarlo: escribe s y Enter.
   Si no lo logra, instálalo desde https://nodejs.org (versión LTS) y vuelve a abrir INSTALAR.cmd.
5. El instalador pide:
   - El nombre del dueño. Enter deja «Dueño».
   - El PIN del dueño: 4 números, dos veces. Guárdalo bien: con él se entra a la administración.
6. El sistema queda instalado en C:\MiradorLaCapilla (el instalador lo copia ahí solo). La
   carpeta extraída ya no se usa y se puede borrar.
7. Al final muestra «Instalación terminada» y la dirección del PC, por ejemplo:
       http://192.168.1.20:3000
   Anótala: la necesitan los celulares.

Si ya estaba instalado en otra carpeta (una versión anterior), el instalador trae su base de
datos a C:\MiradorLaCapilla: no se pierden ventas, productos ni usuarios.

Queda instalado así:

- El servidor arranca solo cada vez que se inicia sesión en Windows, sin ventanas.
- El programa «Mirador La Capilla» queda en el escritorio y en el menú Inicio.
  Para tenerlo a mano: clic derecho › «Anclar a la barra de tareas».
- Si Windows pregunta si Node.js puede usar la red, marca «Redes privadas» y acepta.

Recomendado: en el router del local, reserva la IP del PC de caja (reserva DHCP o IP fija).
Así la dirección no cambia y no hay que volver a configurar los celulares.


PASO 2 · INSTALAR LA APP EN CADA CELULAR
----------------------------------------

1. Pasa el archivo MiradorLaCapilla.apk al celular. Puedes conectarlo por USB y copiarlo a
   «Descargas», o enviarlo por WhatsApp o correo y descargarlo en el celular.
2. Ábrelo desde «Archivos» o «Descargas» › «Instalar».
   Si el celular lo pide, permite «Instalar apps desconocidas» para esa aplicación.
   Si Play Protect avisa, toca «Más detalles» › «Instalar de todas formas».
3. Abre «Mirador La Capilla». En «Conecta con el PC de caja» escribe:
   - Dirección IP: la del paso 1.6.
   - Puerto: 3000.
4. Toca «Probar conexión» y luego «Guardar y continuar».

El celular debe estar en el Wi-Fi del local, no con datos móviles.


PASO 2B · USAR LA APP EN IPHONE
-------------------------------

El APK es solo para Android. En iPhone se usa la misma app desde el PC de caja y se agrega a la
pantalla de inicio: queda con su icono y se abre a pantalla completa, como una app instalada.
No necesita App Store ni cuenta de Apple.

1. Conecta el iPhone al Wi-Fi del local.
2. Abre Safari (tiene que ser Safari) y escribe la dirección del PC de caja, por ejemplo:
       http://192.168.1.20:3000
   Debe salir la pantalla «¿Quién atiende?».
3. Toca el botón Compartir (el cuadro con la flecha hacia arriba) › «Agregar a pantalla de inicio»
   › «Agregar».
4. Desde ahora abre la app con el icono «Mirador» de la pantalla de inicio.
   La dirección del PC se configura sola: no hay pantalla de conexión.

En iPhone funciona todo: mesas, rondas, barra, caja, facturas, inventario y administración.
Diferencias:
- Factura: «Imprimir o guardar PDF» abre las opciones de impresión del iPhone. Para guardarla,
  toca Compartir › «Guardar en Archivos» o envíala por WhatsApp.
- Ubicación: el mapa del bar y de los proveedores funciona, pero «Mi ubicación» y «Seguirme» no,
  porque el iPhone solo comparte la ubicación con páginas seguras (HTTPS).
- Si la IP del PC cambia, hay que volver a agregar el icono con la dirección nueva. Por eso se
  recomienda reservar la IP del PC en el router.

Esto también sirve en una tablet o en un Android sin el APK: abre la dirección en Chrome y usa
«Agregar a pantalla principal» o «Instalar app».


PASO 3 · PRIMERA CONFIGURACIÓN (LA HACE EL DUEÑO)
-------------------------------------------------

El sistema ya trae el menú de La Capilla: 38 productos en 7 categorías (Cócteles, Vinos,
Cervezas, Bebidas, Shots, Refajos y Jarras) con sus precios. No trae ventas, mesas ni personal.
En el PC, abre «Mirador La Capilla», elige el perfil del dueño y escribe su PIN. En el menú de
la izquierda:

1. Ajustes: revisa los datos del negocio, la propina sugerida, el impuesto y la ubicación.
2. Inventario: carga cuántas unidades hay de lo embotellado (Corona, Poker, Águila, Club,
   Gatorade, Hatsu, Agua, Agua con gas, Hit, Gaseosas, Bretaña y Pony malta). Entran en 0 y se
   ven como «Agotado» hasta cargar el conteo. Lo preparado (cócteles, shots, jarras, refajos,
   vinos, sodas y tamarindos) ya tiene 999 disponibles y no hace falta contarlo.
3. Productos: el costo de cada producto es provisional (el 40 % del precio). Corrígelo con el
   costo real; también se actualiza solo al registrar una compra en Compras.
4. Mesas: crea cada mesa con su número y zona (Terraza, Salón…).
5. Usuarios: un perfil por persona, con su rol y su PIN de 4 números.
   - Mesero: abre mesas y toma pedidos.
   - Barra: prepara las rondas.
   - Caja: cobra y factura.
   - Todo en uno: hace todo lo anterior.
6. Proveedores: opcional, para registrar compras y surtido.

Cada persona entra con su propio perfil y PIN. Así cada venta queda a nombre de quien la hizo.


USO DIARIO
----------

- Al llegar, enciende el PC de caja e inicia sesión en Windows. El servidor arranca solo.
- Abre «Mirador La Capilla» en el PC. En los celulares, abre la app.
- Arriba de las pantallas se ve el estado: «Conectado» significa que todo funciona.
- No apagues el PC de caja mientras haya celulares trabajando.
- Copias de seguridad: el sistema hace una copia diaria automática (guarda las últimas 14).
  El dueño también puede hacer una en Respaldos › «Hacer copia ahora» y descargarla.
  Es buena idea guardar una copia en una USB cada semana.


SI ALGO NO FUNCIONA
-------------------

El programa del PC no abre o muestra error:
  Cierra sesión de Windows y vuelve a entrar. Si sigue, haz doble clic en INSTALAR.cmd otra
  vez: no borra los datos.

El programa del PC se ve sin colores, sin iconos o desordenado:
  Faltan archivos de la versión web. Instala con el paquete nuevo (INSTALAR.cmd): la copia a
  C:\MiradorLaCapilla y comprueba que no falte ninguno.

Un celular dice que no hay conexión:
  1. Revisa que esté en el Wi-Fi del local.
  2. En el navegador del celular abre  http://IP-DEL-PC:3000/health
     Si sale {"ok":true…}, la red está bien: revisa la IP escrita en la app
     (botón «Cambiar servidor» en la pantalla de perfiles).
     Si no carga, revisa que el PC esté encendido y conectado al mismo Wi-Fi que el celular.
  3. Si la IP del PC cambió, mira «Si cambia el Wi-Fi o la IP del PC», abajo.

Si cambia el Wi-Fi o la IP del PC:
  Al conectar el PC a otro Wi-Fi (o si el router le da otra dirección), la IP cambia y los
  celulares dejan de encontrarlo. Los datos no se pierden; solo hay que darles la dirección nueva.
  1. Conecta el PC y los celulares al mismo Wi-Fi.
  2. En el PC, haz doble clic en DIAGNOSTICO.cmd: muestra la dirección nueva, por ejemplo
     http://192.168.1.67:3000
  3. Android (APK): en la pantalla de perfiles toca «Cambiar servidor», escribe la IP nueva y el
     puerto 3000, «Probar conexión» y «Guardar».
  4. iPhone: borra el icono «Mirador» (mantén pulsado › Eliminar marcador), abre la dirección
     nueva en Safari y vuelve a «Agregar a pantalla de inicio».
  5. Para que no vuelva a pasar: en el router, reserva la IP del PC de caja (reserva DHCP).

Algo más no funciona:
  Haz doble clic en DIAGNOSTICO.cmd (en la carpeta del paquete o en C:\MiradorLaCapilla).
  Revisa el servidor, la versión web, la red y el firewall, y guarda el informe
  «Diagnostico Mirador.txt» en el escritorio. Envíalo a soporte.

Se olvidó un PIN:
  El dueño lo cambia en Usuarios. Si es el PIN del dueño, contacta al equipo de soporte.

Un perfil quedó bloqueado:
  Tras varios PIN incorrectos el perfil se bloquea unos minutos. Espera y vuelve a intentar.

Registro técnico: la carpeta «logs» de la instalación guarda lo que hace el servidor cada día.
Si pides ayuda, envía el archivo del día.


DESINSTALAR
-----------

En C:\MiradorLaCapilla: clic derecho en deploy\windows\desinstalar-inicio-automatico.ps1
› «Ejecutar con PowerShell». Quita el arranque automático y los accesos directos, pero no borra
los datos (server\data) ni las copias (server\backups).
