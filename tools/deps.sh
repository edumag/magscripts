#!/bin/bash

## deps.sh gestiona las dependencias de los scripts de magscripts declaradas
## en la cabecera de cada script: las lista, comprueba cuáles faltan y las
## instala con apt o snap.
##
## Uso: deps.sh list|check|install [--script <nombre>] [--servidor] [--dry-run]
##
## Subcomandos:
##   list      Muestra las dependencias declaradas y su estado.
##   check     Comprueba las dependencias. Devuelve 1 si falta alguna
##             dependencia instalable con apt o snap.
##   install   Instala con apt o snap las dependencias instalables que falten.
##
## Opciones:
##   --script <nombre>   Limita la salida a las dependencias de ese script.
##   --servidor          Incluye los launchers de servidor (ignorados por
##                       defecto, sus dependencias son del servidor).
##   --dry-run           Muestra lo que se instalaría sin ejecutarlo.
##
## Clasificación de dependencias:
##   sistema   Comandos garantizados por el sistema base; no se comprueban.
##   interno   Scripts del propio proyecto; no se instalan.
##   manual    No están en apt ni snap de Ubuntu/Debian; se avisan pero no fallan.
##   apt       Se comprueban y, si faltan, se instalan con apt-get.
##   snap      Se comprueban y, si faltan, se instalan con snap.
##
## La variable de entorno SUDO decide cómo elevar privilegios (por defecto
## sudo). Con SUDO vacío se invoca apt-get directamente.
##
## @file deps.sh
## @brief Gestor de dependencias declaradas en la cabecera de cada script

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

## Scripts internos del proyecto que aparecen como dependencia de otros.
INTERNAS="magbackup magtrabajos magfzfpreview maggitstatusall gitmag_status"

## Comandos garantizados por el sistema base: no se comprueban ni instalan.
SISTEMA="awk colrm cut date find free grep hostname iconv nice poweroff ps sed sort sync sysctl tee tput uniq"

## Dependencias que se instalan con snap.
SNAPS="imgcat"

## Dependencias que no se instalan con apt ni snap en Ubuntu/Debian.
MANUALES="dokku"

function help() {
    echo "Uso: deps.sh list|check|install [--script <nombre>] [--servidor] [--dry-run]"
    echo ""
    echo "Subcomandos:"
    echo "  list      Muestra las dependencias declaradas y su estado"
    echo "  check     Devuelve 1 si falta alguna dependencia instalable con apt o snap"
    echo "  install   Instala con apt o snap las dependencias instalables que falten"
    echo ""
    echo "Opciones:"
    echo "  --script <nombre>   Limita la salida a las dependencias de ese script"
    echo "  --servidor          Incluye los launchers de servidor (ignorados por defecto)"
    echo "  --dry-run           Muestra lo que se instalaría sin ejecutarlo"
    echo "  -h, --help          Muestra esta ayuda"
}

function minusculas() {
    echo "$1" | tr '[:upper:]' '[:lower:]'
}

function en_lista() {
    case " $2 " in
        *" $1 "*) return 0 ;;
        *) return 1 ;;
    esac
}

## Traduce un comando a su paquete de apt cuando no coinciden los nombres.
function paquete_de() {
    case "$1" in
        convert|composite|magick) echo imagemagick ;;
        xelatex) echo texlive-xetex ;;
        notify-send) echo libnotify-bin ;;
        xdg-open) echo xdg-utils ;;
        tesseract) echo tesseract-ocr ;;
        mysqldump) echo default-mysql-client ;;
        ssh|scp) echo openssh-client ;;
        freshclam|clamscan) echo clamav ;;
        fail2ban-client) echo fail2ban ;;
        zgrep) echo gzip ;;
        docker) echo docker.io ;;
        ping) echo iputils-ping ;;
        snap) echo snapd ;;
        apt-get) echo apt ;;
        fwupdmgr) echo fwupd ;;
        pgrep) echo procps ;;
        chrt) echo util-linux ;;
        *) echo "$1" ;;
    esac
}

function comando_instalado() {
    command -v "$1" >/dev/null 2>&1 && return 0
    # En Ubuntu el paquete bat instala el comando batcat
    [ "$1" = "bat" ] && command -v batcat >/dev/null 2>&1 && return 0
    return 1
}

## Lista los scripts ejecutables del proyecto: mag* a nivel 2 y, solo si se
## pide con --servidor o --script, los launchers del servidor (sus
## dependencias son del servidor y se ignoran por defecto).
function scripts() {
    {
        find "$REPO_DIR" -mindepth 2 -maxdepth 2 -type f -executable -name 'mag*' \
            -not -path '*/lib/*' -not -path '*/tests/*' \
            -not -path '*/openspec/*' -not -path '*/templates/*'
        if [ "$INCLUIR_SERVIDOR" = "1" ] || [ -n "$FILTRO" ]; then
            find "$REPO_DIR/servidor/launchers" -maxdepth 1 -type f
        fi
    } | sort
}

## Extrae "script<TAB>dependencias" de la línea ## Dependencias: de la cabecera
## de cada script. El valor queda vacío si el script no declara la línea.
function dependencias() {
    local fichero nombre valor
    while IFS= read -r fichero; do
        nombre="$(basename "$fichero")"
        valor="$(awk '
            /^[ \t]*#/ {
                if ($0 ~ /^[ \t]*##+[ \t]*[Dd]ependencias[ \t]*:/) {
                    linea = $0
                    sub(/^[ \t]*##+[ \t]*[Dd]ependencias[ \t]*:[ \t]*/, "", linea)
                    sub(/[ \t\r]+$/, "", linea)
                    print linea
                    exit
                }
                next
            }
            /^[ \t]*$/ { next }
            { exit }
        ' "$fichero")"
        printf '%s\t%s\n' "$nombre" "$valor"
    done < <(scripts)
}

## Emite filas "script|dependencia|clase|paquete|estado".
function evaluar() {
    local script deps_lista dep base paquete
    local -a partes
    while IFS=$'\t' read -r script deps_lista; do
        [ -z "$script" ] && continue
        [ -n "$FILTRO" ] && [ "$script" != "$FILTRO" ] && continue
        if [ -z "$deps_lista" ]; then
            printf '%s|(sin declarar)|error|-|SIN_DECLARAR\n' "$script"
            continue
        fi
        if [ "$(minusculas "$deps_lista")" = "ninguna" ]; then
            printf '%s|ninguna|ninguna|-|ninguna\n' "$script"
            continue
        fi
        IFS=',' read -r -a partes <<< "$deps_lista"
        for dep in "${partes[@]}"; do
            dep="$(echo "$dep" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
            [ -z "$dep" ] && continue
            base="$(minusculas "$dep")"
            if en_lista "$base" "$SISTEMA"; then
                printf '%s|%s|sistema|-|sistema\n' "$script" "$dep"
                continue
            fi
            if en_lista "$base" "$INTERNAS"; then
                printf '%s|%s|interno|-|interno\n' "$script" "$dep"
                continue
            fi
            if en_lista "$base" "$SNAPS"; then
                if comando_instalado "$dep"; then
                    printf '%s|%s|snap|%s|ok\n' "$script" "$dep" "$dep"
                else
                    printf '%s|%s|snap|%s|FALTA_SNAP\n' "$script" "$dep" "$dep"
                fi
                continue
            fi
            if en_lista "$base" "$MANUALES"; then
                if comando_instalado "$dep"; then
                    printf '%s|%s|manual|-|ok\n' "$script" "$dep"
                else
                    printf '%s|%s|manual|-|manual\n' "$script" "$dep"
                fi
                continue
            fi
            paquete="$(paquete_de "$dep")"
            if comando_instalado "$dep"; then
                printf '%s|%s|apt|%s|ok\n' "$script" "$dep" "$paquete"
            else
                printf '%s|%s|apt|%s|FALTA\n' "$script" "$dep" "$paquete"
            fi
        done
    done < <(dependencias)
}

MODO=""
FILTRO=""
DRY_RUN=0
INCLUIR_SERVIDOR=0

## SUDO define cómo elevar privilegios; vacío significa sin sudo.
SUDO="${SUDO-sudo}"

while [ $# -gt 0 ]; do
    case "$1" in
        list|check|install) MODO="$1"; shift ;;
        --script)
            if [ $# -lt 2 ] || [ -z "$2" ]; then
                echo "Error: --script necesita un nombre de script" >&2
                exit 2
            fi
            FILTRO="$2"
            shift 2
            ;;
        --script=*) FILTRO="${1#--script=}"; shift ;;
        --servidor) INCLUIR_SERVIDOR=1; shift ;;
        --dry-run) DRY_RUN=1; shift ;;
        -h|--help) help; exit 0 ;;
        *)
            echo "Error: opción desconocida '$1'" >&2
            help >&2
            exit 2
            ;;
    esac
done

if [ -z "$MODO" ]; then
    help >&2
    exit 2
fi

if [ ! -d "$REPO_DIR" ]; then
    echo "Error: no se encuentra el repositorio en $REPO_DIR" >&2
    exit 1
fi

DATOS="$(evaluar)"

if [ -z "$DATOS" ]; then
    if [ -n "$FILTRO" ]; then
        echo "Aviso: no hay dependencias declaradas para '$FILTRO'." >&2
    else
        echo "Aviso: no se encontraron dependencias en las cabeceras de los scripts." >&2
    fi
    exit 0
fi

case "$MODO" in
    list)
        printf '%-24s %-16s %-24s %s\n' SCRIPT DEPENDENCIA PAQUETE ESTADO
        ok=0; faltan=0; manuales=0; sistema=0; internas=0; sin_deps=0; sin_declarar=0
        while IFS='|' read -r script dep _ paquete estado; do
            [ -z "$script" ] && continue
            printf '%-24s %-16s %-24s %s\n' "$script" "$dep" "$paquete" "$estado"
            case "$estado" in
                ok) ok=$((ok + 1)) ;;
                FALTA|FALTA_SNAP) faltan=$((faltan + 1)) ;;
                manual) manuales=$((manuales + 1)) ;;
                sistema) sistema=$((sistema + 1)) ;;
                interno) internas=$((internas + 1)) ;;
                ninguna) sin_deps=$((sin_deps + 1)) ;;
                SIN_DECLARAR) sin_declarar=$((sin_declarar + 1)) ;;
            esac
        done <<< "$DATOS"
        echo
        echo "Resumen: $ok instaladas, $faltan faltantes, $manuales manuales, $sistema del sistema, $internas internas, $sin_deps sin dependencias"
        if [ "$sin_declarar" -gt 0 ]; then
            echo "Aviso: $sin_declarar scripts sin línea '## Dependencias:' en la cabecera" >&2
        fi
        ;;

    check)
        salida=0
        manuales=0
        faltan=0
        declare -A vistos=()
        while IFS='|' read -r script dep _ paquete estado; do
            [ -z "$script" ] && continue
            case "$estado" in
                FALTA)
                    if [ -z "${vistos[$dep]:-}" ]; then
                        echo "  - $dep (paquete: $paquete)"
                        vistos[$dep]=1
                        faltan=$((faltan + 1))
                    fi
                    salida=1
                    ;;
                FALTA_SNAP)
                    if [ -z "${vistos[$dep]:-}" ]; then
                        echo "  - $dep (snap: $paquete)"
                        vistos[$dep]=1
                        faltan=$((faltan + 1))
                    fi
                    salida=1
                    ;;
                manual)
                    if [ -z "${vistos[$dep]:-}" ]; then
                        echo "  ~ $dep (instalación manual)"
                        vistos[$dep]=1
                        manuales=$((manuales + 1))
                    fi
                    ;;
                SIN_DECLARAR)
                    echo "  ! $script (sin línea '## Dependencias:' en la cabecera)"
                    salida=1
                    ;;
            esac
        done <<< "$DATOS"
        if [ "$faltan" -eq 0 ]; then
            echo "Todas las dependencias instalables están presentes."
        else
            echo
            echo "Faltan $faltan dependencias instalables. Instálalas con: make deps-install"
        fi
        if [ "$manuales" -gt 0 ]; then
            echo "Hay $manuales dependencias de instalación manual (no hacen fallar la comprobación)."
        fi
        exit "$salida"
        ;;

    install)
        declare -A apt_pendientes=()
        declare -A snap_pendientes=()
        while IFS='|' read -r script dep _ paquete estado; do
            [ -z "$script" ] && continue
            case "$estado" in
                FALTA) apt_pendientes["$paquete"]="$dep" ;;
                FALTA_SNAP) snap_pendientes["$paquete"]="$dep" ;;
            esac
        done <<< "$DATOS"

        if [ "${#apt_pendientes[@]}" -eq 0 ] && [ "${#snap_pendientes[@]}" -eq 0 ]; then
            echo "No hay dependencias pendientes de instalar."
            exit 0
        fi

        apt_lista=()
        snap_lista=()
        if [ "${#apt_pendientes[@]}" -gt 0 ]; then
            mapfile -t apt_lista < <(printf '%s\n' "${!apt_pendientes[@]}" | sort)
        fi
        if [ "${#snap_pendientes[@]}" -gt 0 ]; then
            mapfile -t snap_lista < <(printf '%s\n' "${!snap_pendientes[@]}" | sort)
        fi

        if [ "${#apt_lista[@]}" -gt 0 ] && ! command -v apt-get >/dev/null 2>&1; then
            echo "Error: apt-get no está disponible; no se pueden instalar: ${apt_lista[*]}" >&2
            exit 1
        fi
        if [ "${#snap_lista[@]}" -gt 0 ] && ! command -v snap >/dev/null 2>&1; then
            echo "Error: snap no está disponible; no se pueden instalar: ${snap_lista[*]}" >&2
            exit 1
        fi

        if [ "${#apt_lista[@]}" -gt 0 ]; then
            echo "Paquetes a instalar con apt: ${apt_lista[*]}"
        fi
        if [ "${#snap_lista[@]}" -gt 0 ]; then
            echo "Paquetes a instalar con snap: ${snap_lista[*]}"
        fi

        prefijo=()
        if [ -n "${SUDO:-}" ]; then
            read -r -a prefijo <<< "$SUDO"
        fi

        if [ "$DRY_RUN" = "1" ]; then
            if [ "${#apt_lista[@]}" -gt 0 ]; then
                echo "[dry-run] ${SUDO:+$SUDO }apt-get install -y ${apt_lista[*]}"
            fi
            if [ "${#snap_lista[@]}" -gt 0 ]; then
                echo "[dry-run] ${SUDO:+$SUDO }snap install ${snap_lista[*]}"
            fi
            exit 0
        fi

        salida=0
        if [ "${#apt_lista[@]}" -gt 0 ]; then
            "${prefijo[@]}" apt-get install -y "${apt_lista[@]}" || salida=$?
        fi
        if [ "${#snap_lista[@]}" -gt 0 ]; then
            "${prefijo[@]}" snap install "${snap_lista[@]}" || salida=$?
        fi
        exit "$salida"
        ;;
esac
