#!/bin/bash

## descriptions.sh genera un bloque Markdown con la descripción y las
## dependencias de cada script leyéndolas de la cabecera del propio script.
##
## Por defecto escribe el Markdown por la salida estándar para poder añadirlo
## a readme.md. Con --update sustituye el bloque entre los marcadores de
## readme.md de forma automática.
##
## Uso: descriptions.sh [--update]
##
## Opciones:
##   --update    Actualiza el bloque de scripts de readme.md
##   -h, --help  Muestra esta ayuda
##
## @file descriptions.sh
## @brief Genera Markdown con las descripciones de las cabeceras de los scripts

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
README="$REPO_DIR/readme.md"

MARCA_INICIO='<!-- INICIO: sección generada por tools/descriptions.sh (no editar a mano) -->'
MARCA_FIN='<!-- FIN: sección generada por tools/descriptions.sh -->'

function help() {
    echo "Uso: descriptions.sh [--update]"
    echo ""
    echo "Genera Markdown con la descripción y dependencias de cada script"
    echo "a partir de la cabecera de cada uno."
    echo ""
    echo "Por defecto escribe el Markdown por la salida estándar."
    echo ""
    echo "Opciones:"
    echo "  --update    Sustituye el bloque de scripts entre los marcadores de readme.md"
    echo "  -h, --help  Muestra esta ayuda"
}

## Extrae la descripción de la cabecera: usa @brief si existe o, si no,
## el primer párrafo de comentarios de la cabecera.
function descripcion() {
    awk '
        NR == 1 && /^#!/ { next }
        {
            if ($0 ~ /^[ \t]*#/) {
                linea = $0
                sub(/^[ \t]*#+[ \t]?/, "", linea)
                sub(/[ \t\r]+$/, "", linea)
                lineas[++n] = linea
                next
            }
            if ($0 ~ /^[ \t]*$/) next
            exit
        }
        END {
            for (i = 1; i <= n; i++) {
                if (lineas[i] ~ /^@brief[ \t]+/) {
                    sub(/^@brief[ \t]+/, "", lineas[i])
                    print lineas[i]
                    exit
                }
            }
            i = 1
            while (i <= n && lineas[i] ~ /^[ \t]*$/) i++
            while (i <= n && lineas[i] ~ /^@(file|version|date|author|copyright|internal)[ \t]/) {
                i++
                while (i <= n && lineas[i] ~ /^[ \t]*$/) i++
            }
            resultado = ""
            while (i <= n && lineas[i] !~ /^[ \t]*$/) {
                if (resultado != "") resultado = resultado " "
                resultado = resultado lineas[i]
                i++
            }
            gsub(/[ \t]+/, " ", resultado)
            sub(/^ /, "", resultado)
            print resultado
        }
    ' "$1"
}

## Extrae el valor de la línea "## Dependencias:" de la cabecera.
function dependencias() {
    awk '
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
    ' "$1"
}

function minusculas() {
    echo "$1" | tr '[:upper:]' '[:lower:]'
}

## Devuelve los directorios que contienen scripts mag*, ordenados.
function directorios() {
    while IFS= read -r fichero; do
        rel="${fichero#"$REPO_DIR"/}"
        printf '%s\n' "${rel%%/*}"
    done < <(find "$REPO_DIR" -mindepth 2 -maxdepth 2 -type f -executable -name 'mag*' \
        -not -path '*/lib/*' -not -path '*/tests/*' \
        -not -path '*/openspec/*' -not -path '*/templates/*') | sort -u
}

function scripts_de_dir() {
    find "$1" -maxdepth 1 -type f -executable -name 'mag*' | sort
}

## Imprime un script como sección Markdown con su descripción y dependencias.
function imprimir_script() {
    local fichero="$1" nivel="$2"
    local nombre desc deps
    nombre="$(basename "$fichero")"
    desc="$(descripcion "$fichero")"
    deps="$(dependencias "$fichero")"
    printf '%s %s\n\n' "$nivel" "$nombre"
    if [ -n "$desc" ]; then
        printf '%s\n\n' "$desc"
    fi
    if [ -n "$deps" ] && [ "$(minusculas "$deps")" != "ninguna" ]; then
        printf '*Dependencias*: %s\n\n' "$deps"
    fi
}

## Genera el bloque Markdown completo de scripts agrupados por directorio.
function generar_markdown() {
    local dir fichero primero_dir=1 primero_script launchers
    while IFS= read -r dir; do
        if [ "$primero_dir" = "1" ]; then
            primero_dir=0
        else
            printf -- '-----\n\n'
        fi
        printf '## %s\n\n' "$dir"
        primero_script=1
        while IFS= read -r fichero; do
            [ -z "$fichero" ] && continue
            if [ "$primero_script" = "1" ]; then
                primero_script=0
            else
                printf -- '-----\n\n'
            fi
            imprimir_script "$fichero" "###"
        done < <(scripts_de_dir "$REPO_DIR/$dir")
        launchers="$REPO_DIR/$dir/launchers"
        if [ "$dir" = "servidor" ] && [ -d "$launchers" ]; then
            if [ "$primero_script" = "1" ]; then
                primero_script=0
            else
                printf -- '-----\n\n'
            fi
            printf '### launchers\n\n'
            printf 'Launcher scripts para comandos de servidor en `servidor/launchers/`.\n\n'
            while IFS= read -r fichero; do
                [ -z "$fichero" ] && continue
                imprimir_script "$fichero" "####"
            done < <(find "$launchers" -maxdepth 1 -type f | sort)
        fi
    done < <(directorios)
}

MODO="stdout"

while [ $# -gt 0 ]; do
    case "$1" in
        --update) MODO="update"; shift ;;
        -h|--help) help; exit 0 ;;
        *)
            echo "Error: opción desconocida '$1'" >&2
            help >&2
            exit 2
            ;;
    esac
done

if [ ! -d "$REPO_DIR" ]; then
    echo "Error: no se encuentra el repositorio en $REPO_DIR" >&2
    exit 1
fi

GENERADO="$(generar_markdown)"

if [ -z "$GENERADO" ]; then
    echo "Error: no se encontraron scripts para describir." >&2
    exit 1
fi

if [ "$MODO" = "stdout" ]; then
    printf '%s\n' "$GENERADO"
    exit 0
fi

if [ ! -r "$README" ]; then
    echo "Error: no se puede leer $README" >&2
    exit 1
fi

if ! grep -Fxq "$MARCA_INICIO" "$README" || ! grep -Fxq "$MARCA_FIN" "$README"; then
    echo "Error: readme.md no contiene los marcadores de inicio y fin de descripciones." >&2
    echo "Añade estas líneas a readme.md:" >&2
    echo "  $MARCA_INICIO" >&2
    echo "  $MARCA_FIN" >&2
    exit 1
fi

tmp_bloque="$(mktemp)"
tmp_readme="$(mktemp)"
trap 'rm -f "$tmp_bloque" "$tmp_readme"' EXIT
printf '%s\n' "$GENERADO" > "$tmp_bloque"

awk -v inicio="$MARCA_INICIO" -v fin="$MARCA_FIN" -v bloque="$tmp_bloque" '
    $0 == inicio {
        print
        while ((getline linea < bloque) > 0) print linea
        close(bloque)
        dentro = 1
        next
    }
    $0 == fin { dentro = 0 }
    !dentro { print }
' "$README" > "$tmp_readme"

cat "$tmp_readme" > "$README"
echo "readme.md actualizado."
