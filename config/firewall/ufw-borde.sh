#!/usr/bin/env bash
# Reglas de ufw del nodo de borde (instancia en la nube). Direcciones de ejemplo.
# Es la única máquina con puertos públicos. Requiere net.ipv4.ip_forward=1.
set -euo pipefail

IF_PUBLICA="<IF_PUBLICA>"
TUN_SERVIDOR=10.200.0.1
TUN_CONTROL=10.200.0.2
TUN_ALMACENAMIENTO=10.200.0.3

ufw default deny incoming
ufw default allow outgoing
ufw default deny routed
ufw logging low

# WireGuard: los nodos de casa cambian de puerto de origen por NAT, por eso no se limita la dirección
ufw allow 51820/udp

# Servicios públicos atendidos por HAProxy
ufw allow in on "$IF_PUBLICA" to any port 25565 proto tcp comment 'mc-java-haproxy'
ufw allow in on "$IF_PUBLICA" to any port 19134 proto tcp comment 'mc-geyser-tcp-haproxy'

# Administración y métricas, solo por el túnel
ufw allow in on wg0 from "$TUN_CONTROL" to any port 22 proto tcp comment 'ssh-control'
ufw allow in on wg0 from "$TUN_ALMACENAMIENTO" to any port 9100 proto tcp comment 'node_exporter'

# Reenvío hacia el servidor (DNAT de Bedrock y Geyser UDP)
ufw route allow in on "$IF_PUBLICA" out on wg0 to "$TUN_SERVIDOR" port 19132 proto tcp comment 'mc-bedrock-tcp'
ufw route allow in on "$IF_PUBLICA" out on wg0 to "$TUN_SERVIDOR" port 19132 proto udp comment 'mc-bedrock-udp'
ufw route allow in on "$IF_PUBLICA" out on wg0 to "$TUN_SERVIDOR" port 19134 proto udp comment 'mc-geyser-udp'

ufw --force enable
