#!/usr/bin/env bash
# Envoltorio: avisa al servicio de monitoreo al iniciar, al terminar bien y al fallar.
# La URL de aviso es un secreto: vive en un archivo con modo 600, fuera del repositorio.
URL="$(cat "$HOME/.config/restic/hc-url")"
ping() { curl -fsS -m 10 --retry 3 -o /dev/null --data-raw "$2" "$URL$1"; }

ping /start ""
if out=$("$HOME/bin/mc-backup.sh" 2>&1); then
  echo "$out"
  ping "" "$(echo "$out" | tail -n 5)"
else
  rc=$?
  echo "$out"
  ping /fail "$(echo "$out" | tail -n 10)"
  exit "$rc"
fi
