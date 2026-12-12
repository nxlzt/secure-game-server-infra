# Red WireGuard

## Topología

Los cuatro nodos forman una malla completa: cada uno tiene a los otros tres como peers. Cada peer tiene una sola dirección permitida (`/32`), así que un nodo solo puede enviar tráfico desde su propia dirección de túnel.

| Característica | Detalle |
|---|---|
| Puerto | 51820/udp en todos los nodos |
| Subred del túnel | 10.200.0.0/24 (ejemplo) |
| Nodos de casa entre sí | Se conectan por sus direcciones de red local |
| Nodo de borde | Se conecta a la IP pública del sitio. Los nodos de casa le envían un mensaje de mantenimiento cada 25 segundos (`PersistentKeepalive`) para mantener abierta la ruta por NAT |
| Reenvío entre peers | El borde no reenvía tráfico entre peers |

Plantilla de configuración: [wg0.conf.example](../config/wireguard/wg0.conf.example).

## Reglas de firewall asociadas

- En los nodos de casa, el puerto 51820/udp solo se acepta desde las direcciones de red local de los otros nodos de casa.
- En el borde, 51820/udp se acepta desde cualquier origen, porque los nodos de casa llegan con puertos de origen cambiantes por NAT.

## Verificación

```bash
sudo wg show wg0                 # handshake reciente con cada peer
ip -brief address show wg0       # dirección del nodo dentro del túnel
```

Un handshake reciente descarta al túnel como causa de un problema. Si SSH falla con un handshake válido, el problema está en la capa SSH (ver [migración del nodo de control](migracion-del-nodo-de-control.md)).

## Orden de arranque

Los servicios que escuchan en la dirección del túnel deben iniciar después de WireGuard. Se resuelve con un ajuste de systemd (`After=` y `Wants=` sobre `wg-quick@wg0.service`):

- Para SSH: [sshd-despues-de-wireguard.conf.example](../config/ssh/sshd-despues-de-wireguard.conf.example).
- Para el gestor de usuario que ejecuta los contenedores: ver [migración del nodo servidor](migracion-del-nodo-servidor.md).

## Persistencia con NetworkManager

Cuando NetworkManager administra la interfaz del túnel, una conexión creada solo en caliente no sobrevive a un reinicio. Hay que guardarla como conexión persistente y habilitada. Se comprobó reiniciando los cuatro nodos y confirmando que el túnel sube solo.

## Dependencia de la IP pública

El nodo de borde usa la IP pública del sitio como endpoint de los peers de casa, y varias reglas dependen de ella. Ver [cambio de IP pública](../runbooks/cambio-de-ip-publica.md).
