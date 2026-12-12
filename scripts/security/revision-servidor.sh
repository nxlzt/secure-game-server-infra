#!/usr/bin/env bash
# Revisión diaria en el nodo servidor: bloqueos de salida no previstos y uso de memoria.
# Uso: revision-servidor.sh [IP_DE_PRUEBA_A_IGNORAR]
set -uo pipefail
IGNORAR="${1:-NO_IGNORAR}"

echo "== Bloqueos de salida en 24 horas (sin las pruebas deliberadas) =="
sudo journalctl -k --since "-24h" -g 'mc-egress-drop' -o cat | grep -v "$IGNORAR" || echo "ninguno"

echo
echo "== Memoria de los contenedores =="
podman stats --no-stream --format "table {{.Name}}\t{{.MemUsage}}\t{{.MemPerc}}"
