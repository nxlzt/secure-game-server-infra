# Firewall por nodo

Cada nodo tiene política de entrada denegada por defecto y reglas por interfaz y por origen. Los scripts con las reglas están en [config/firewall](../config/firewall).

## Nodo servidor

| Entrada | Interfaz | Origen | Motivo |
|---|---|---|---|
| 51820/udp | Red local | Dirección de red local de control y de almacenamiento | WireGuard |
| 22/tcp | wg0 | Control | Administración |
| 25565/tcp | wg0 | Borde | Java |
| 19132/tcp y 19132/udp | wg0 | Borde | Bedrock dedicado |
| 19134/tcp y 19134/udp | wg0 | Borde | Geyser |
| 9100/tcp y 9882/tcp | wg0 | Almacenamiento y monitoreo | Métricas |

Los puertos publicados por Podman sin privilegios atraviesan la cadena de entrada, así que el firewall del host sí los filtra.

## Nodo de almacenamiento y monitoreo

| Entrada | Interfaz | Origen | Motivo |
|---|---|---|---|
| 51820/udp | Red local | Dirección de red local de servidor y control | WireGuard |
| 22/tcp | wg0 | Control | Administración |
| 22/tcp | wg0 | Servidor | Respaldos por SFTP |

## Nodo de borde

| Entrada | Interfaz | Origen | Motivo |
|---|---|---|---|
| 51820/udp | Pública | Cualquiera | WireGuard |
| 25565/tcp | Pública | Cualquiera | Java, atendido por HAProxy |
| 19134/tcp | Pública | Cualquiera | Geyser TCP, atendido por HAProxy |
| 22/tcp | wg0 | Control | Administración |
| 9100/tcp | wg0 | Almacenamiento y monitoreo | Métricas |

Reenvío (política `deny routed` por defecto) desde la interfaz pública hacia el túnel, solo hacia el servidor:

| Destino | Motivo |
|---|---|
| 19132/tcp y 19132/udp | Bedrock dedicado |
| 19134/udp | Geyser UDP |

Los límites por IP se aplican antes, en nftables. Ver [defensa del borde](defensa-del-borde.md).

## Nodo de control

Acepta WireGuard solo desde las direcciones de red local de servidor y almacenamiento. No acepta SSH entrante: su servidor SSH está deshabilitado. Se usa un solo gestor de firewall (ufw o firewalld), nunca los dos.

## Reglas de mantenimiento

- Verificar que el firewall esté habilitado como servicio y no solo cargado en memoria: `systemctl is-enabled ufw` y `sudo nft list ruleset`.
- Antes de borrar reglas por número, releer la lista tras cada borrado: la numeración se desplaza.
- Comprobar en qué nodo se está antes de pegar un bloque de comandos.
- Al cambiar una dirección, enumerar todas las referencias antes de editar: `sudo grep -rn '<IP_ANTERIOR>' /etc/ufw /etc/haproxy /etc/nftables-*`.
- Al terminar, verificar que no queden referencias: `sudo nft list ruleset | grep -c '<IP_ANTERIOR>'` debe devolver 0.
