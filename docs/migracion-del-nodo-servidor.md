# Migración del nodo servidor (Fedora, sin privilegios y SELinux)

## Resumen

Se trasladó el rol de servidor de juego a otro equipo sin interrumpir el acceso administrativo ni modificar la malla WireGuard. El trabajo incluyó preparar un nodo Fedora para contenedores sin privilegios bajo SELinux, migrar los datos conservando propietarios, cortar el tráfico desde el borde y reasignar el acceso SSH al nuevo nodo de control, retirando después los accesos antiguos.

## Motivación

El equipo que actuaba como servidor mostraba inestabilidad de hardware, con cuelgues bajo carga. El rol pasó a un nodo de hardware estable y el equipo original se reutilizó como nodo de control y puesto de trabajo.

## Decisión: reasignar el significado de las direcciones, no las identidades

| Opción | Evaluación |
|---|---|
| Intercambiar las direcciones de túnel entre ambos equipos | Obliga a cambiar llaves públicas y `AllowedIPs` en los cuatro nodos casi a la vez. Un fallo a mitad del cambio deja sin acceso al único nodo remoto, que solo se recuperaría desde la consola del proveedor |
| Mantener la malla intacta y cambiar el significado de cada dirección (elegida) | Una dirección pasa a ser servidor y la otra control. Solo cambian reglas de firewall y destinos de reenvío. Cada paso es reversible y se aplica por el túnel existente |

Consecuencia: cada nodo conserva su llave privada y su dirección. La numeración deja de coincidir con el orden histórico de los equipos, por lo que se documenta.

## Fase 1: inventario (solo lectura)

Se midió el tamaño de los datos, el espacio disponible y el estado de los servicios. Una trampa habitual: `sudo du -sh /srv/minecraft/*` falla si el directorio pertenece a otro usuario, porque el comodín lo expande la shell del usuario y no `sudo`.

```bash
sudo du -sh /srv/minecraft/
sudo sh -c 'du -sh /srv/minecraft/*'
```

## Fase 2: preparación del nodo

Esta fase está automatizada en el [playbook de Ansible](../automation/ansible/prepare-server-node.yml).

Usuario de servicio sin privilegios:

```bash
sudo useradd -u <UID> --create-home --shell /usr/sbin/nologin <USUARIO_SERVICIO>
grep <USUARIO_SERVICIO> /etc/subuid /etc/subgid
sudo loginctl enable-linger <USUARIO_SERVICIO>
sudo install -d -o <USUARIO_SERVICIO> -g <USUARIO_SERVICIO> -m 700 /srv/minecraft
```

- Se fija el UID para que la ruta de los quadlets (`/etc/containers/systemd/users/<UID>/`) coincida entre nodos.
- `subuid` y `subgid` son los rangos de IDs que usa el modo sin privilegios.
- `linger` mantiene los servicios activos sin sesión abierta.
- La cuenta no tiene contraseña ni shell de login. Se accede con `machinectl shell <USUARIO_SERVICIO>@`.

Delegación de cgroups. Se verificó que los límites de memoria funcionan:

```bash
sudo machinectl shell <USUARIO_SERVICIO>@ /usr/bin/podman run --rm --memory=64m docker.io/library/alpine cat /sys/fs/cgroup/memory.max
# esperado: 67108864
```

SELinux en modo Enforcing. Los volúmenes necesitan la etiqueta `Z`, combinada con `:U`:

```ini
Volume=/srv/minecraft/<servicio>:/data:U,Z
```

Firewall persistente. El `ufw` figuraba como activo, pero su servicio estaba deshabilitado: las reglas se habían cargado a mano y se habrían perdido en el siguiente reinicio.

```bash
systemctl is-enabled ufw
sudo nft list ruleset | grep -c ufw     # 0 significa que no hay reglas cargadas
sudo systemctl enable --now ufw
```

Otros ajustes: instalar `systemd-container` y fijar un nombre de host estático. El nombre dinámico derivado del DNS inverso exponía una dirección IPv6 pública en prompts y registros.

## Fase 3: migración de datos con propietarios consistentes

Con `:U`, los archivos pertenecen a un subuid distinto en cada equipo. Para conservar los propietarios tal como los ve el contenedor, el empaquetado se hace dentro del espacio de nombres del usuario:

```bash
# Origen (usuario de servicio, contenedores detenidos)
umask 077
podman unshare tar --numeric-owner -czpf ~/mc-data.tgz -C /srv/minecraft .
sha256sum ~/mc-data.tgz

# Transporte: scp por el túnel y comparación del hash

# Destino (usuario de servicio)
podman unshare tar --numeric-owner -xzpf ~/mc-data.tgz -C /srv/minecraft
podman unshare ls -ln /srv/minecraft      # propietarios 1000:1000 dentro del espacio de nombres
```

El archivo contiene secretos de plugins. Se crea con modo 600, viaja solo por el túnel y se elimina de ambos equipos tras verificar la copia. Los datos originales se conservan hasta tener un respaldo verificado en el destino.

## Fase 4: quadlets y validación

1. Instalar los quadlets como root en `/etc/containers/systemd/users/<UID>/`.
2. Durante las pruebas, publicar puertos en loopback. En producción, solo en la dirección del túnel.
3. Arrancar por partes (proxy, servidores y resto) vigilando la memoria.

| Comprobación | Comando | Resultado esperado |
|---|---|---|
| Arranque de los servidores | `journalctl _UID=<UID> -g 'Done'` | Una línea por servidor y sin `ERROR` |
| Confinamiento SELinux | `ps -eZ` | Procesos `java` y `bedrock_server` con tipo `container_t` y categorías MCS distintas |
| Denegaciones AVC | `ausearch -m avc -ts today --raw` | Solo `nosuid_transition`, un aviso conocido de podman sin efecto sobre los datos |
| DNS de la red de contenedores | `podman exec <servicio> getent hosts <dominio>` | Resuelve |
| Puertos publicados | `ss -tulpn` | Solo en la dirección prevista |

Presupuesto de memoria. El pico de arranque de cada JVM supera su memoria asignada en 0,5 a 1 GiB. Se midió con `podman stats` y se verificó que la suma de límites cabe en la RAM, descontando sistema y caché.

Orden de arranque. Si los puertos se publican en la dirección del túnel, el gestor de usuario debe iniciar después de WireGuard:

```ini
# /etc/systemd/system/user@<UID>.service.d/wireguard.conf
[Unit]
After=wg-quick@wg0.service network-online.target
Wants=wg-quick@wg0.service network-online.target
```

## Fase 5: corte y reglas de firewall

El detalle del corte está en [corte al nodo servidor](corte-al-nodo-servidor.md). Puntos propios de esta migración:

- El servidor solo acepta los puertos de juego desde la dirección del borde y por la interfaz del túnel.
- En el borde, antes de editar se enumeraron todas las referencias a la dirección anterior y se respaldaron los archivos. Las reglas de reenvío se recrearon con comandos y no editando archivos de reglas a mano.
- La prueba de alcance desde el borde es `timeout 3 bash -c '</dev/tcp/<IP_SERVIDOR>/<PUERTO>'`. Solo cubre TCP. El tráfico UDP se valida con un cliente real.

## Fase 6: acceso del nuevo nodo de control

1. Generar en el nuevo control una llave dedicada con passphrase: `ssh-keygen -t ed25519 -a 100 -C <ETIQUETA> -f ~/.ssh/<NOMBRE_LLAVE>`.
2. Autorizarla en los demás nodos desde el control anterior, que aún conserva el acceso, limitando el origen con `from="<IP_CONTROL>"`.
3. Abrir el puerto 22 en cada nodo solo desde la IP del nuevo control y por el túnel.
4. Verificar las huellas de host antes del primer acceso: comparar `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` en cada nodo con `ssh-keygen -l -F <IP>` en el cliente.
5. Probar el acceso desde el nuevo control a todos los nodos.
6. Solo entonces retirar el acceso anterior, ejecutando los cambios desde el nuevo control. La llave se identifica por huella y no por número de línea: `ssh-keygen -lf ~/.ssh/authorized_keys`.
7. Deshabilitar el servidor SSH del nuevo control y confirmar con `ss -tlnp | grep ':22'` (sin salida).

En el servidor, `sshd` queda restringido con `ListenAddress` a la dirección del túnel y `AllowUsers <USUARIO>@<IP_CONTROL>`, y arranca después de WireGuard. Ver [acceso SSH](acceso-ssh.md).

## Lecciones

- El comodín lo expande la shell, no `sudo`. Un error de archivo inexistente puede ser solo un problema de permisos.
- Un firewall activo no es un firewall persistente. Verificar el servicio y las reglas realmente cargadas.
- En SELinux, usar `Z` en los volúmenes. Las AVC `nosuid_transition` de podman son benignas. Las denegaciones de archivos sobre `container_t` no lo son.
- Bajo `:U`, migrar con `podman unshare tar --numeric-owner` y no con `cp` o `rsync` como root.
- Reasignar el significado de las direcciones reduce el riesgo frente a cambiar identidades criptográficas, cuando el único acceso a un nodo es el túnel.
- Añadir el acceso nuevo antes de retirar el antiguo, y retirar desde el nuevo control.
- Comprobar en qué nodo se está antes de aplicar un bloque de comandos. Reglas pensadas para el servidor se aplicaron por error en el borde. No causaron daño, pero el servidor siguió sin sus reglas hasta revisar `ufw status`.
- Borrar reglas por número exige releer la lista tras cada borrado. Repetir `ufw delete N` borró otra regla porque la numeración se desplaza. Hubo que restaurar la regla de SSH del control.
- Borrar las copias sobrantes de archivos con llaves (por ejemplo `wg0.conf.bak`) al terminar.
- Fijar el nombre de host antes de documentar, para no filtrar una dirección IPv6 pública en capturas.
