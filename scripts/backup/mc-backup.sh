#!/usr/bin/env bash
# Respaldo en caliente de los servidores de juego con restic.
# Congela los mundos, respalda, reanuda, aplica retención y verifica una muestra.
set -uo pipefail

REPO='sftp:<ALIAS_ALMACENAMIENTO>:<RUTA_REPOSITORIO>'
H="$HOME"
SSHOPTS="-F $H/.ssh/config -i $H/.ssh/<LLAVE_RESPALDO> -o IdentitiesOnly=yes -o UserKnownHostsFile=$H/.ssh/known_hosts -o BatchMode=yes"
# restic corre dentro del espacio de nombres del usuario para poder leer los datos del rootless.
# Dentro de ese espacio el usuario aparece como UID 0, por eso ssh recibe rutas absolutas.
RESTIC=(podman unshare restic -r "$REPO"
  -o sftp.command="ssh $SSHOPTS <ALIAS_ALMACENAMIENTO> -s sftp"
  --password-file "$H/.config/restic/password")
JAVA_SERVERS=(lobby java survival)
BACKUP_DIRS=(/srv/minecraft/proxy /srv/minecraft/lobby /srv/minecraft/java /srv/minecraft/survival /srv/minecraft/bedrock)

# Reanuda el guardado pase lo que pase (también si el respaldo falla)
resume_all() {
  for c in "${JAVA_SERVERS[@]}"; do
    podman exec "$c" rcon-cli save-on >/dev/null 2>&1
  done
  podman exec bedrock send-command save resume >/dev/null 2>&1
}
trap resume_all EXIT

T0=$(date +%s)

# 1. Java: guardar y congelar
for c in "${JAVA_SERVERS[@]}"; do
  podman exec "$c" rcon-cli save-off || { echo "FALLO save-off $c"; exit 1; }
  podman exec "$c" rcon-cli save-all flush || { echo "FALLO flush $c"; exit 1; }
done

# 2. Bedrock: save hold y esperar confirmación (máximo 30 intentos)
podman exec bedrock send-command save hold || { echo "FALLO save hold"; exit 1; }
ok=0
for i in $(seq 1 30); do
  sleep 2
  n=$(podman logs bedrock 2>&1 | wc -l)
  podman exec bedrock send-command save query >/dev/null 2>&1
  sleep 2
  if podman logs bedrock 2>&1 | tail -n +"$((n+1))" | grep -q 'Data saved'; then ok=1; break; fi
done
[ "$ok" = 1 ] || { echo "FALLO: Bedrock no confirmó el guardado"; exit 1; }

# 3. Respaldo con todo congelado.
# --ignore-ctime: la opción :U de los volúmenes cambia el ctime de todos los archivos en cada arranque.
START=$(date +%s)
"${RESTIC[@]}" backup --tag minecraft --ignore-ctime \
  --exclude '/srv/minecraft/*/plugins/spark/tmp' "${BACKUP_DIRS[@]}" || { echo "FALLO backup"; exit 1; }
echo "Congelado durante $(( $(date +%s) - START )) s (aprox.)"

# 4. Reanudar
resume_all
trap - EXIT
echo "Congelado total: $(( $(date +%s) - T0 )) s"

# 5. Retención y verificación de una muestra rotativa del 5 % de los datos
"${RESTIC[@]}" forget --tag minecraft --group-by tags --keep-daily 7 --keep-weekly 4 --keep-monthly 3 --prune || exit 1
"${RESTIC[@]}" check --read-data-subset=5% || exit 1
echo "RESPALDO OK $(date -Is)"
