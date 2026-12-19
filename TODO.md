# TODO

## [x] Makefile

Crear makefile para automatizar la instalación de dependencias de los scripts y la instalación con ficheros .desktop de los scipts que permitan ser ejecutados sin terminal como es el caso de magCopyTextCapture.

Hecho: `make help` lista los objetivos. `make install` instala symlinks en `~/.local/bin` y entradas `.desktop`; `make deps-check` / `make deps-install` gestionan las dependencias declaradas en `readme.md`.

## [ ] magScriptsMenu

Detectar si tenemos instalado zenity y si es así utilizarlo para el menu.

## [x] Las dependencias de cada script deben estar en la cabecera de cada uno de los scripts.

Hecho: cada script y launcher declara su línea `## Dependencias:` en la cabecera; `tools/deps.sh` (y `make deps-*`) lee las cabeceras en lugar de `readme.md`, cuyas líneas `*Dependencias*:` quedan sincronizadas. Las dependencias de los launchers de `servidor/launchers` se ignoran por defecto en `deps-*` (se incluyen con `SERVIDOR=1` o `--servidor`).

## [ ] magTransformarImagenes

En caso de ser lanzado sin argumentos pedir los ficheros a transformar mediante un diálogo gráfico (zenity) si está disponible, o mediante una entrada de texto en terminal si no.


