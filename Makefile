# Makefile de magscripts
#
# Automatiza la instalación de las dependencias declaradas en la cabecera de
# cada script y la instalación de los scripts con sus entradas .desktop. Los
# scripts se instalan como symlinks en $(PREFIX)/bin; las rutas internas de
# cada script se resuelven con readlink -f, así que los symlinks funcionan
# correctamente.
#
# Uso: make <objetivo> [PREFIX=...] [DRY_RUN=0|1] [SCRIPT=...] [SERVIDOR=0|1] [SUDO=...]

SHELL := /bin/bash
.DEFAULT_GOAL := help

## Prefijo de instalación
PREFIX ?= $(HOME)/.local
## Directorio de binarios
BINDIR := $(PREFIX)/bin
## Directorio de entradas .desktop
APPDIR := $(PREFIX)/share/applications
## 1 muestra los comandos sin ejecutarlos
DRY_RUN ?= 0
## Limita deps-list/deps-check/deps-install a un script
SCRIPT ?=
## 1 incluye los launchers de servidor en deps-* (se ignoran por defecto)
SERVIDOR ?= 0
## Comando para elevar privilegios en deps-install (vacío: sin sudo)
SUDO ?= sudo

## Directorio raíz del repositorio
REPO_DIR := $(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))
## Herramienta que gestiona las dependencias declaradas en la cabecera de cada script
DEPS_TOOL := $(REPO_DIR)/tools/deps.sh
## Scripts mag* instalables (directorio/archivo, sin librerías ni plantillas)
SCRIPTS := $(shell find "$(REPO_DIR)" -mindepth 2 -maxdepth 2 -type f -executable -name 'mag*' -not -path '*/lib/*' -not -path '*/tests/*' -not -path '*/openspec/*' -not -path '*/templates/*' | sort)
## Scripts que se instalan con entrada .desktop (se ejecutan sin terminal)
DESKTOP_SCRIPTS := magCopyTextCapture magScreenshotRegion magScriptsMenu magTransformarImagenes
## Directorio de iconos de las entradas .desktop
ICON_DIR := $(REPO_DIR)/texto/templates/edumag

##@ Ayuda

help: ## Muestra esta ayuda
	@echo "Uso: make <objetivo> [PREFIX=...] [DRY_RUN=0|1] [SCRIPT=...] [SERVIDOR=0|1] [SUDO=...]"
	@awk 'BEGIN {FS = ":.*##"} \
		/^##@/ { printf "\n%s\n", substr($$0, 5) } \
		/^[a-zA-Z0-9_-]+:.*##/ { printf "  %-18s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)
	@echo ""
	@echo "Variables:"
	@awk '/^## / { doc = substr($$0, 4); next } \
		/^[A-Z_]+ *[:?]?=/ { if (doc != "") { match($$0, /^[A-Z_]+/); printf "  %-10s %s\n", substr($$0, RSTART, RLENGTH), doc; doc = "" } }' $(MAKEFILE_LIST)
	@echo ""
	@echo "Valores actuales: PREFIX=$(PREFIX) DRY_RUN=$(DRY_RUN) SCRIPT=$(SCRIPT) SERVIDOR=$(SERVIDOR) SUDO=$(SUDO)"

##@ Dependencias

deps-list: ## Lista las dependencias declaradas en la cabecera de cada script y su estado
	@$(DEPS_TOOL) list $(if $(SCRIPT),--script "$(SCRIPT)",) $(if $(filter 1,$(SERVIDOR)),--servidor,)

deps-check: ## Comprueba las dependencias; falla si falta alguna instalable
	@$(DEPS_TOOL) check $(if $(SCRIPT),--script "$(SCRIPT)",) $(if $(filter 1,$(SERVIDOR)),--servidor,)

deps-install: ## Instala con apt o snap las dependencias instalables que falten
	@SUDO="$(SUDO)" $(DEPS_TOOL) install $(if $(SCRIPT),--script "$(SCRIPT)",) $(if $(filter 1,$(SERVIDOR)),--servidor,) $(if $(filter 1,$(DRY_RUN)),--dry-run,)

##@ Instalación

desktop-list: ## Lista los scripts que pueden instalarse con entrada .desktop
	@printf '%s\n' $(DESKTOP_SCRIPTS)

install: install-scripts install-desktop ## Instala los scripts y las entradas .desktop
	@echo ""
	@echo "Instalado en $(PREFIX). Comprueba dependencias con: make deps-check"

install-scripts: ## Instala los scripts como symlinks en $(BINDIR)
	@mkdir -p "$(BINDIR)"
	@conflictos=0; for s in $(SCRIPTS); do \
		nombre=$$(basename "$$s"); \
		destino="$(BINDIR)/$$nombre"; \
		if [ -L "$$destino" ] && [ "$$(readlink "$$destino")" = "$$s" ]; then \
			echo "  = $$nombre (ya instalado)"; \
			continue; \
		fi; \
		if [ -e "$$destino" ] && [ ! -L "$$destino" ]; then \
			echo "  ! $$nombre: '$$destino' existe y no es un symlink; se omite" >&2; \
			conflictos=$$((conflictos + 1)); \
			continue; \
		fi; \
		if [ "$(DRY_RUN)" = "1" ]; then \
			echo "  + $$destino -> $$s"; \
		else \
			ln -sfn "$$s" "$$destino"; \
			echo "  + $$nombre"; \
		fi; \
	done; \
	if [ "$$conflictos" -gt 0 ]; then \
		echo "Hay $$conflictos conflictos: resuelve o borra esos archivos y repite 'make install'." >&2; \
		exit 1; \
	fi

install-desktop: install-scripts ## Instala las entradas .desktop en $(APPDIR) (requiere los scripts)
	@mkdir -p "$(APPDIR)"
	@$(call instalar_desktop,magCopyTextCapture,Captura una porción de pantalla y copia al portapapeles el texto OCR,$(ICON_DIR)/magCopyTextCapture-icono.png)
	@$(call instalar_desktop,magScreenshotRegion,Captura una región de pantalla y copia su ruta al portapapeles,$(ICON_DIR)/magScreenshotRegion-icono.png)
	@$(call instalar_desktop,magScriptsMenu,Menú lanzador de los scripts de magscripts,$(ICON_DIR)/magScriptsMenu-icono.png)
	@$(call instalar_desktop,magTransformarImagenes,Convierte imágenes a JPG con opciones de tamaño,$(ICON_DIR)/magTransformarImagenes-icono.png)
	@update-desktop-database "$(APPDIR)" >/dev/null 2>&1 || true

define instalar_desktop
	if [ "$(DRY_RUN)" = "1" ]; then \
		echo "  [dry-run] $(APPDIR)/$(1).desktop"; \
	else \
		printf '[Desktop Entry]\nType=Application\nVersion=1.0\nName=%s\nComment=%s\nExec=%s\nIcon=%s\nTerminal=false\nCategories=Utility;\nStartupNotify=true\nX-MagScripts=1\n' \
			'$(1)' '$(2)' '$(BINDIR)/$(1)' '$(3)' > "$(APPDIR)/$(1).desktop"; \
		echo "  + $(1).desktop"; \
	fi
endef

uninstall: ## Desinstala los symlinks y las entradas .desktop instaladas
	@for s in $(SCRIPTS); do \
		nombre=$$(basename "$$s"); \
		destino="$(BINDIR)/$$nombre"; \
		if [ -L "$$destino" ] && [ "$$(readlink "$$destino")" = "$$s" ]; then \
			if [ "$(DRY_RUN)" = "1" ]; then \
				echo "  [dry-run] borrar $$destino"; \
			else \
				rm "$$destino"; \
				echo "  - $$nombre"; \
			fi; \
		fi; \
	done
	@for nombre in $(DESKTOP_SCRIPTS); do \
		destino="$(APPDIR)/$$nombre.desktop"; \
		if [ -f "$$destino" ] && grep -q '^X-MagScripts=1$$' "$$destino"; then \
			if [ "$(DRY_RUN)" = "1" ]; then \
				echo "  [dry-run] borrar $$destino"; \
			else \
				rm "$$destino"; \
				echo "  - $$nombre.desktop"; \
			fi; \
		fi; \
	done
	@update-desktop-database "$(APPDIR)" >/dev/null 2>&1 || true
