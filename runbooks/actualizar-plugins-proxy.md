# Actualizar los plugins del proxy

Aplica a Geyser y Floodgate, que permiten la interoperabilidad entre Java y Bedrock.

1. Descargar las nuevas versiones desde las fuentes oficiales.
2. Detener el servicio del proxy:

   ```bash
   systemctl --user stop proxy.service
   ```

3. Copiar los archivos actuales a una carpeta de respaldo temporal, fuera del volumen de datos activo.
4. Reemplazar los archivos dentro del volumen del contenedor. Usar `podman unshare` para operar con el usuario con el que corre el contenedor y evitar problemas de permisos.
5. Iniciar el proxy y revisar en los registros que ambos componentes cargan sin errores:

   ```bash
   systemctl --user start proxy.service
   podman logs proxy | tail -n 50
   ```

6. Confirmar la conectividad real desde un cliente Bedrock.
7. Conservar los archivos antiguos un tiempo prudente antes de borrarlos, por si hay que revertir.
