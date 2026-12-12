# Restaurar un respaldo

Sirve para recuperar datos y para probar que un respaldo realmente arranca.

## Restaurar la última instantánea en un directorio temporal

En un nodo sin privilegios, anteponer `podman unshare` a los comandos de restic.

```bash
export RESTIC_REPOSITORY="sftp:<HOST_ALMACENAMIENTO>:<RUTA_REPOSITORIO>"
export RESTIC_PASSWORD_FILE="<RUTA_ARCHIVO_CLAVE>"

restic snapshots --tag minecraft
restic restore latest --tag minecraft --target /tmp/restore-test
```

## Verificar un servidor restaurado sin exponerlo a la red

```bash
podman run --rm --network none --memory=1g \
  -v /tmp/restore-test/<RUTA>/<SERVIDOR>:/data:Z \
  <IMAGEN_DEL_SERVIDOR>
```

Con `--network none` la copia de prueba no puede interferir con el entorno de producción.

## Resultado esperado

El servidor carga el mundo y la configuración restaurados. En la prueba realizada, una restauración de cerca de 5.900 archivos (1,1 GiB) tardó unos 40 segundos.

## Al terminar

Eliminar la copia restaurada. Contiene secretos, por ejemplo el secreto de reenvío del proxy.

```bash
rm -rf /tmp/restore-test
```
