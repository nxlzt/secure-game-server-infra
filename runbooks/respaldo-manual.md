# Respaldo manual

Ejecutar siempre como el usuario de servicio que posee los datos, nunca como root.

## Escenario A: contenedores activos

Se invoca el mismo servicio que usa el temporizador, de modo que el flujo completo (quiescencia, retención, verificación y aviso al monitor) es idéntico al automático:

```bash
systemctl --user start mc-backup.service
journalctl --user -u mc-backup.service -f
```

## Escenario B: contenedores detenidos

Con los servidores apagados no hay escrituras en curso y los archivos son consistentes. Dos opciones:

1. Iniciar los contenedores y proceder como en el escenario A. Es la opción más simple.
2. Respaldo en frío directamente con restic:

```bash
podman ps                                # confirmar que ningún contenedor está activo

export RESTIC_REPOSITORY="<REPOSITORIO_SFTP>"
export RESTIC_PASSWORD_FILE="<RUTA_ARCHIVO_CLAVE>"

podman unshare restic backup <DIR_SERVIDOR_1> <DIR_SERVIDOR_2> <DIR_SERVIDOR_N> \
  --ignore-ctime --tag manual

restic snapshots --tag manual
```

Notas:

- Usar la misma lista explícita de directorios del script.
- Etiquetar con `--tag manual` para distinguir estas instantáneas de las automáticas.
- Un respaldo en frío no aplica retención ni verificación. No sustituye a la ejecución completa del script.
- No ejecutarlo mientras un contenedor esté arrancando o deteniéndose.
