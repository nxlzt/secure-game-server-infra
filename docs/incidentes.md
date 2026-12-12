# Incidentes y soluciones

Registro de los problemas que aparecieron durante el proyecto, con su causa y su solución.

| Área | Síntoma | Causa | Solución | Detalle |
|---|---|---|---|---|
| Contenedores | Bedrock se reiniciaba cada 5 segundos tras activar la contención de salida | El entrypoint de la imagen cambia de UID y `NoNewPrivileges=true` lo impide. El firewall no era la causa | Arrancar el contenedor directamente con `User=1000` y quitar las variables `UID` y `GID`, conservando el endurecimiento | [contención saliente](contencion-saliente.md) |
| Proxy | Un cliente Bedrock por Geyser autenticaba y se desconectaba con End of stream | Velocity exigía PROXY protocol y Geyser, conectado internamente, no enviaba la cabecera | `use-haproxy-protocol: true` en Geyser | [corte al nodo servidor](corte-al-nodo-servidor.md) |
| Respaldos | restic no abría el repositorio dentro de `podman unshare` | Dentro del espacio de nombres el usuario aparece como UID 0 y ssh buscaba su configuración en el directorio de root | Rutas absolutas para `-F`, `-i` y `UserKnownHostsFile` | [respaldos](respaldos.md) |
| Respaldos | Se respaldaron datos ajenos al proyecto | La ruta respaldada era el directorio padre | Lista explícita de directorios y limpieza con `forget --prune` | [respaldos](respaldos.md) |
| Respaldos | El tiempo con los mundos congelados subió de 2 a 12 segundos sin cambiar el script | `:U` hace un `chown` recursivo en cada arranque, cambia el `ctime` y restic relee todo | `--ignore-ctime` | [respaldos](respaldos.md) |
| Respaldos | Una alerta de fallo habría quedado tapada | La URL de aviso apuntaba al check de otro servicio | Un check por tarea y prueba de fallo real | [respaldos](respaldos.md) |
| Respaldos | Un `check` normal no revela corrupción interna | Solo valida estructura | `--read-data-subset` en cada ejecución | [respaldos](respaldos.md) |
| Respaldos | Archivos temporales distintos en cada ejecución | El perfilador del servidor crea archivos `.tmp` con nombre nuevo | Excluir ese directorio | [respaldos](respaldos.md) |
| Respaldos | El respaldo programado falló | Los contenedores estaban detenidos y el script no podía congelar los mundos | Procedimiento manual. Mejora de diseño propuesta | [respaldos](respaldos.md), [respaldo manual](../runbooks/respaldo-manual.md) |
| Acceso | SSH rechazaba la llave en todos los nodos con el túnel funcionando | Nombre de llave reutilizado con otro contenido más `IdentitiesOnly yes` | Restaurar la llave original con otro nombre y fijarla en la configuración | [migración del nodo de control](migracion-del-nodo-de-control.md) |
| Acceso | La conexión del túnel no sobrevivía a un reinicio | Una conexión de NetworkManager creada en caliente no era persistente | Guardarla como persistente y habilitada | [red WireGuard](red-wireguard.md) |
| Transferencia | `rsync` fallaba con protocol version mismatch | El `.bashrc` remoto imprimía un logo en sesiones no interactivas | Salir antes en sesiones no interactivas con `[[ $- != *i* ]] && return` | [transferir archivos](../runbooks/transferir-archivos-entre-nodos.md) |
| Monitoreo | La cadencia real del latido era de 2 minutos y no de 1 | Alertmanager solo reenvía cuando el tiempo transcurrido supera el intervalo | Documentar el valor medido | [monitoreo](monitoreo.md) |
| Monitoreo | Alertas de objetivo caído tras recuperar conectividad | Un monitor aislado no puede alcanzar los demás nodos | Se resolvieron solas. Regla de inhibición pendiente | [monitoreo](monitoreo.md) |
| Firewall | El firewall figuraba activo pero se habría perdido al reiniciar | El servicio estaba deshabilitado y las reglas se cargaron a mano | `systemctl enable --now ufw` y verificar con `nft list ruleset` | [migración del nodo servidor](migracion-del-nodo-servidor.md) |
| Firewall | Reglas del servidor aplicadas en el borde | Un bloque de comandos se pegó en el nodo equivocado | Revisar el estado, aplicar en el nodo correcto y comprobar el host antes de cada bloque | [migración del nodo servidor](migracion-del-nodo-servidor.md) |
| Firewall | Se borró una regla de SSH sin querer | Repetir `ufw delete N` borra otra regla porque la numeración se desplaza | Restaurar la regla. Releer la lista tras cada borrado | [migración del nodo servidor](migracion-del-nodo-servidor.md) |
| Sistema | `sudo du -sh /srv/minecraft/*` fallaba por permisos | El comodín lo expande la shell del usuario, no `sudo` | `sudo sh -c 'du -sh /srv/minecraft/*'` | [migración del nodo servidor](migracion-del-nodo-servidor.md) |
| Red | Reglas que dependían de la IP pública quedaron obsoletas | La IP pública doméstica es dinámica y cambió | Inventario de dependencias. Automatización pendiente | [cambio de IP pública](../runbooks/cambio-de-ip-publica.md) |
