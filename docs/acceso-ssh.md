# Acceso SSH

## Objetivo

Que la administración solo sea posible por el túnel privado, sin SSH en interfaces públicas.

## Medidas

| Medida | Detalle |
|---|---|
| SSH escucha solo en la dirección del túnel | `ListenAddress` con la IP de WireGuard. Ver [sshd-tunel.conf.example](../config/ssh/sshd-tunel.conf.example) |
| Usuario y origen fijos | `AllowUsers <usuario>@<IP_CONTROL>` |
| Orden de arranque | Un ajuste de systemd hace que SSH inicie después de WireGuard. Ver [sshd-despues-de-wireguard.conf.example](../config/ssh/sshd-despues-de-wireguard.conf.example) |
| Llaves restringidas por origen | `from="<IP_CONTROL>"` en `authorized_keys`. Una llave filtrada no sirve desde otra red. Ver [authorized_keys.example](../config/ssh/authorized_keys.example) |
| Llave de respaldos limitada | Solo SFTP y solo desde la IP del servidor |
| El control no acepta SSH entrante | Su servidor SSH está deshabilitado |
| Huellas de host verificadas | Antes del primer acceso se compara la huella del cliente con la del nodo |

## Validación

Se reiniciaron los cuatro nodos y se confirmó en cada uno que:

1. El túnel sube solo al arrancar.
2. SSH responde únicamente en la IP del túnel.
3. No hay regresión en el acceso administrativo.

## El control es una identidad, no una máquina

El nodo de control queda definido por tres elementos. Cualquier equipo que los tenga puede actuar como control.

| Elemento | Función |
|---|---|
| Llave privada WireGuard del peer de control | Su llave pública está autorizada en los demás nodos |
| Llave SSH privada | Su llave pública está en `authorized_keys` de cada nodo |
| Credencial de elevación de privilegios | Necesaria para tareas administrativas |

## Peer de emergencia (propuesto)

Para reconstruir el control desde un medio externo tras un fallo del equipo:

- Un peer WireGuard adicional, con su propia llave y dirección de túnel, registrado en todos los nodos antes de la emergencia. No se clona la identidad del control: clonarla impide revocar una sin afectar a la otra.
- Reglas de firewall preparadas para SSH desde esa dirección y para WireGuard desde la red local.
- Una memoria USB cifrada con LUKS que contenga la configuración WireGuard del peer, una llave SSH con passphrase, los `known_hosts` y un runbook con el mapa de red.
- Fuera de la memoria USB: credenciales de la consola de la nube, claves de cifrado de respaldos y secretos de alertas. Viven en un gestor de contraseñas.
- Si el medio se pierde, se elimina el peer en todos los nodos y se emite uno nuevo.
- Simulacro periódico desde otro equipo con el control apagado.
- Limitación: el borde no reenvía tráfico entre peers. Fuera de la red local solo se alcanzaría el borde, por lo que hay que definir un salto SSH antes de necesitarlo.

## Procedimientos relacionados

- [Rotación de llaves SSH](../runbooks/rotacion-de-claves-ssh.md)
- [Recuperar el acceso a la instancia en la nube](../runbooks/recuperar-acceso-a-la-instancia.md)
- [Migración del nodo de control](migracion-del-nodo-de-control.md)
