# magscripts

version: 1.0.1

Colección de scripts de Bash para automatizar diversas tareas en sistemas Linux y ayudarnos en tareas de desarrollo de software.

## Instalación

El repositorio incluye un `Makefile` para instalar los scripts, sus dependencias y las entradas `.desktop` de los scripts que se pueden ejecutar sin terminal.

```bash
make help           # Lista los objetivos disponibles
make deps-list      # Muestra las dependencias declaradas en la cabecera de cada script y su estado
make deps-check     # Comprueba si falta alguna dependencia
make deps-install   # Instala con apt o snap las dependencias instalables que falten
make desktop-list   # Lista los scripts que pueden generar una entrada .desktop
make install        # Instala los scripts (symlinks) y las entradas .desktop en ~/.local
make uninstall      # Desinstala los symlinks y las entradas .desktop
```

Variables: `PREFIX` (por defecto `~/.local`), `DRY_RUN=1` (muestra lo que se haría sin ejecutarlo), `SCRIPT=<nombre>` (limita las dependencias a un script concreto), `SERVIDOR=1` (incluye los launchers de `servidor/launchers`, cuyas dependencias son del servidor y se ignoran por defecto) y `SUDO` (comando para elevar privilegios en `deps-install`).

Las dependencias se declaran en la línea `## Dependencias:` de la cabecera de cada script; las líneas `*Dependencias*:` de este readme se mantienen sincronizadas con ellas. Las instalables se instalan con `apt-get` y las marcadas como snap (como `imgcat`) con `snap`. Las dependencias de los launchers de `servidor/launchers` se ignoran en `deps-list`/`deps-check`/`deps-install` salvo que se indique `SERVIDOR=1` (o `--servidor` / `--script <launcher>` directamente).

<!-- INICIO: sección generada por tools/descriptions.sh (no editar a mano) -->
## backup

### magBackup

magBackup facilita la creación de copias de seguridad automáticas para tus archivos, bases de datos MySQL y PostgreSQL, tanto locales como en contenedores Docker o Dokku. Organiza las copias en archivos mensuales completos y diarios incrementales para optimizar el espacio y la recuperación.

*Dependencias*: tar, bzip2, mysqldump, docker, nice, sudo, date, hostname

-----

### magRsync

magRsync permite sincronizar directorios entre diferentes ordenadores de manera eficiente, utilizando rsync para transferir solo los cambios y mantener tus archivos actualizados en múltiples ubicaciones.

*Dependencias*: rsync

-----

## desarrollo

### magBuscarEnlacesRotos

magBuscarEnlacesRotos escanea tu sitio web para detectar enlaces rotos, generando un reporte detallado que te ayuda a mantener la integridad y usabilidad de tu página web.

*Dependencias*: wget, xdg-open

-----

### magComprobarWeb

magComprobarWeb verifica rápidamente si tu sitio web está operativo, realizando comprobaciones básicas de conectividad para asegurarte de que tus visitantes puedan acceder sin problemas.

*Dependencias*: curl

-----

### magLastModifiedFiles

magLastModifiedFiles te muestra una lista de los archivos modificados recientemente en un directorio, ideal para rastrear cambios en proyectos de desarrollo o mantener un registro de actividades recientes.

*Dependencias*: find, grep, sed

-----

### magText2json

magText2json transforma archivos de texto plano en formato JSON, facilitando la integración de datos textuales en aplicaciones que requieren estructuras de datos más organizadas.

*Dependencias*: xclip, jq, vim

-----

### magUrlDecode

magUrlDecode decodifica URLs codificadas, convirtiendo caracteres especiales de vuelta a su forma legible, útil para trabajar con enlaces web y parámetros de consulta.

-----

### magUrlEncode

magUrlEncode codifica URLs, convirtiendo caracteres especiales en su representación segura para web, asegurando que tus enlaces funcionen correctamente en navegadores y servidores.

-----

### magVimBrokenSessions

magVimBrokenSessions identifica y elimina sesiones rotas de Vim que pueden quedar abiertas, liberando recursos del sistema y evitando conflictos al editar archivos.

*Dependencias*: find

-----

### magVimRemote

magVimRemote te permite abrir archivos en una sesión existente de Vim desde cualquier lugar, facilitando la edición remota y colaborativa de código.

*Dependencias*: xclip, vim

-----

### magVimServer

magVimServer inicia Vim en modo servidor, cargando automáticamente sesiones guardadas para retomar tu trabajo exactamente donde lo dejaste.

*Dependencias*: vim

-----

## git

### magGitAddedOrModifiedFiles

magGitAddedOrModifiedFiles muestra una lista clara de los archivos añadidos o modificados en tus repositorios Git, ayudándote a revisar cambios antes de hacer commits.

*Dependencias*: git

-----

### magGitCambiosRealizados

magGitCambiosRealizados lista todos los commits realizados en un repositorio Git, proporcionando un historial completo de los cambios para seguimiento y auditoría.

*Dependencias*: git

-----

### magGitStatusAll

magGitStatusAll verifica el estado de múltiples proyectos Git de una vez, alertándote sobre cambios sin commitear o repositorios que necesitan atención.

*Dependencias*: git

-----

## imagenes

### magLogoInImage

magLogoInImage añade automáticamente un logo a tus imágenes, permitiéndote personalizar la posición y crear versiones marcadas de tus fotos de manera eficiente.

*Dependencias*: composite, zenity

-----

### magTransformarImagenes

magTransformarImagenes convierte imágenes al formato JPG con dimensiones específicas, optimizando tus archivos para web o presentaciones sin perder calidad.

*Dependencias*: convert, zenity, xclip

-----

## internet

### magComprobarConexion

magComprobarConexion monitorea continuamente la conexión a internet, notificándote cuando se restablece después de una interrupción para mantenerte informado.

*Dependencias*: ping, notify-send

-----

### magDeviceListLocal

magDeviceListLocal lista los dispositivos conectados en la red local utilizando nmap para escanear la red.

*Dependencias*: nmap, hostname, cut, sudo

-----

### magLocapIp

magLocapIp muestra la dirección IP local del sistema.

*Dependencias*: hostname, cut

-----

### magVerIp

magVerIp muestra tu dirección IP actual de manera rápida, útil para configuraciones de red o conexiones remotas.

*Dependencias*: curl

-----

## servidor

### magGoAccessInServer

magGoAccessInServer automatiza la generación y visualización de informes de análisis de logs de acceso web usando GoAccess, facilitando el monitoreo del tráfico del servidor.

*Dependencias*: ssh, scp, docker, xdg-open

-----

### magReportServer

magReportServer ejecuta una serie de scripts para generar un reporte completo del estado del servidor, incluyendo seguridad, servicios y rendimiento.

-----

### launchers

Launcher scripts para comandos de servidor en `servidor/launchers/`.

#### chkrootkit

chkrootkit es un lanzador para el escáner de rootkits chkrootkit, ayudando a detectar posibles compromisos de seguridad en el sistema.

*Dependencias*: chkrootkit

#### clamscan

clamscan es un lanzador para el antivirus ClamAV, permitiendo escanear archivos en busca de malware de manera programada.

*Dependencias*: freshclam, clamscan

#### docker

docker proporciona un estado rápido de los contenedores Docker en ejecución, facilitando la gestión y monitoreo de entornos contenerizados.

*Dependencias*: docker

#### dokku

dokku muestra el estado de las aplicaciones desplegadas con Dokku, ofreciendo una visión general de tus despliegues en la nube.

*Dependencias*: dokku

#### fail2ban

fail2ban reporta el estado del servicio fail2ban, incluyendo IPs bloqueadas por intentos de intrusión, para mantener la seguridad del servidor.

*Dependencias*: fail2ban-client, zgrep, awk, sort, uniq, tee, whois

#### firewall

firewall muestra el estado actual del firewall iptables, permitiéndote verificar las reglas de seguridad activas en el sistema.

*Dependencias*: iptables

#### logcheck

logcheck analiza los logs del sistema en busca de eventos inusuales, enviando reportes por email para alertas de seguridad.

*Dependencias*: sudo, logcheck

#### lynis

lynis ejecuta una auditoría completa de seguridad del sistema usando Lynis, proporcionando recomendaciones para mejorar la protección.

*Dependencias*: lynis

#### system.sh

system.sh muestra información detallada sobre el estado del sistema, incluyendo procesos en ejecución y uso de memoria.

*Dependencias*: ps, free

#### whois_list

whois_list obtiene información detallada sobre listas de IPs usando whois, útil para investigar direcciones sospechosas.

*Dependencias*: whois, grep, cut, colrm, tee

-----

## sistema

### magDockerCleanAll

magDockerCleanAll detiene todos los contenedores Docker, elimina imágenes no utilizadas y limpia el sistema para liberar espacio y recursos.

*Dependencias*: docker

-----

### magLiberarMemoria

magLiberarMemoria optimiza el uso de memoria del sistema, liberando caché y buffers para mejorar el rendimiento cuando es necesario.

*Dependencias*: sudo, sync, sysctl

-----

### magPriorizarProceso

magPriorizarProceso asigna prioridad de tiempo real (FIFO 99) a los procesos que coinciden con el patrón indicado.

*Dependencias*: pgrep, chrt, sudo

-----

### magSoftwareSearch

magSoftwareSearch busca software disponible en múltiples gestores de paquetes (apt, pacman, snap, flatpak, npm), facilitando la instalación de programas. La salida es un documento markdown con las secciones `## Instalados` y `## No instalados`, cada una con una subsección `### <gestor>` por gestor y con el mismo formato en todos los casos: una lista de `- \`paquete\` — descripción`; también se incluyen los paquetes instalados localmente que la búsqueda del repositorio remoto no devuelve.

*Dependencias*: apt-get, snap, flatpak, npm

-----

### magSoftwareUpdate

magSoftwareUpdate actualiza todos los paquetes del sistema a través de diferentes gestores y limpia las cachés y runtimes sin usar, manteniendo tu Linux al día y libre de basura acumulada.

*Dependencias*: npm, flatpak, snap, apt-get, fwupdmgr

-----

## streaming

### magStreamList2icon

magStreamList2icon genera iconos con las imágenes de los streamings de una lista, creando un directorio que lanza directamente los juegos. Si se necesitan imágenes de los juegos en internet se pueden encontrar en por ejemplo: http://www.progettosnaps.net/snaps_en.html.

*Dependencias*: wget, mpv, vlc

-----

## texto

### magMd2html

magMd2html convierte archivos Markdown a HTML usando plantillas personalizadas, generando páginas web atractivas desde texto plano.

*Dependencias*: pandoc, xdg-open

-----

### magMd2pdf

magMd2pdf transforma documentos Markdown en PDFs de alta calidad, perfectos para compartir o imprimir documentación técnica.

*Dependencias*: pandoc, xelatex, xdg-open

-----

### magTranslate

magTranslate traduce texto utilizando la API de Google Translate, convirtiendo texto entre idiomas.

*Dependencias*: curl

-----

## utiles

### magApagar

magApagar verifica el estado de tus trabajos y sesiones antes de apagar el ordenador, asegurándose de que no pierdas trabajo sin guardar.

*Dependencias*: magGitStatusAll, sudo, poweroff, ps, grep, tput

-----

### magCompress

magCompress comprime o descomprime carpetas en formato tar.bz2. Por defecto comprime en el directorio actual, y con `-d`/`--decompress` extrae en el directorio actual.

*Dependencias*: tar, bzip2

-----

### magCopyTextCapture

magCopyTextCapture toma una captura de pantalla de una porción seleccionada y extrae el texto usando OCR, convirtiendo imágenes en texto editable.

*Dependencias*: zenity, flameshot, tesseract, xclip

-----

### magDate2time

magDate2time convierte fechas en formato humano a timestamps Unix, útil para scripting y manipulación de fechas en programas.

*Dependencias*: date

-----

### magFzf

magFzf integra fzf con previsualización personalizada para una búsqueda interactiva mejorada de archivos.

*Dependencias*: fzf, magFzfPreview

-----

### magFzfPreview

magFzfPreview proporciona previsualización avanzada de archivos e imágenes en fzf, mejorando la navegación interactiva.

*Dependencias*: bat, chafa, imgcat, file

-----

### magHelp

magHelp consulta cheatsheets desde cheat.sh para obtener ayuda rápida sobre comandos y lenguajes de programación.

*Dependencias*: curl

-----

### magPass

magPass imprime contraseñas de comandos de manera segura, gestionando credenciales para scripts automatizados.

-----

### magScreenshotRegion

magScreenshotRegion toma una captura de pantalla de una región seleccionada, la guarda como PNG en ~/Imágenes y copia su ruta completa al portapapeles.

*Dependencias*: flameshot, xclip, zenity, python3, notify-send, xdg-open, date

-----

### magScriptsMenu

magScriptsMenu presenta un menú con todos los scripts del proyecto y lanza el que selecciones. En una terminal usa fzf; fuera de ella (por ejemplo desde un atajo de teclado) abre una ventana zenity, y si zenity no está instalado o falla, rofi. El script elegido se abre en una ventana de terminal nueva.

*Dependencias*: fzf, rofi, zenity, terminator

-----

### magText2Filename

magText2Filename convierte frases en nombres de archivos válidos, transliterando caracteres especiales a ASCII.

*Dependencias*: xclip, sed, iconv

-----

### magTime2date

magTime2date transforma timestamps Unix en fechas legibles, facilitando la interpretación de tiempos en logs y bases de datos.

*Dependencias*: date

-----

## video

### magVideo2web

magVideo2web convierte vídeos a formatos optimizados para web, reduciendo el tamaño y mejorando la compatibilidad para streaming online.

*Dependencias*: mencoder, ffmpeg
<!-- FIN: sección generada por tools/descriptions.sh -->
