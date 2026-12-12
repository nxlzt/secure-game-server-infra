#!/usr/bin/env bash
# Revisión diaria en el nodo de borde durante la etapa de caracterización.
set -uo pipefail

echo "== Contadores de límites que se activaron =="
sudo nft list table inet mcguard | grep -B1 -E 'packets [1-9]' || echo "ninguno"

echo
echo "== Decisiones de CrowdSec =="
sudo cscli decisions list

echo
echo "== IP únicas que llegaron a HAProxy en 24 horas =="
sudo journalctl -u haproxy --since "-24h" -o cat | grep -oE '^[0-9.]+' | sort -u | wc -l
