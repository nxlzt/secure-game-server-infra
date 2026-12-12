#!/usr/bin/env bash
# Resume los destinos del tráfico saliente registrado en modo auditoría.
# Uso: resumen-destinos-salida.sh "2026-01-01"
# Un resultado vacío puede significar "sin tráfico" o "registro roto": probar antes el mecanismo
# con una conexión deliberada a un puerto no permitido y comprobar que aparece en el registro.
set -euo pipefail
DESDE="${1:?Uso: $0 FECHA_INICIO}"

journalctl -k --since "$DESDE" -g 'mc-egress:' -o cat \
 | awk '{d="";p="";t=""; for(i=1;i<=NF;i++){
     if($i~/^DST=/)d=substr($i,5); if($i~/^PROTO=/)p=substr($i,7);
     if($i~/^DPT=/)t=substr($i,5)} print p, d, t}' \
 | sort | uniq -c | sort -rn
