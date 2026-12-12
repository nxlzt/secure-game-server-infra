#!/usr/bin/env bash
# Reglas de ufw del nodo servidor. Direcciones de ejemplo.
# Orden importante: primero se permite el acceso administrativo, después se activa el firewall.
set -euo pipefail

TUN_SERVIDOR=10.200.0.1
TUN_CONTROL=10.200.0.2
TUN_ALMACENAMIENTO=10.200.0.3
TUN_BORDE=10.200.0.4

ufw default deny incoming
ufw default allow outgoing
ufw logging low

# WireGuard solo desde las direcciones de la red local de los otros nodos
ufw allow from "<IP_LAN_CONTROL>" to any port 51820 proto udp
ufw allow from "<IP_LAN_ALMACENAMIENTO>" to any port 51820 proto udp

# Administración solo desde el nodo de control, por el túnel
ufw allow in on wg0 from "$TUN_CONTROL" to any port 22 proto tcp comment 'ssh-control'

# Juego: solo desde el borde, por el túnel, hacia la IP del túnel
ufw allow in on wg0 from "$TUN_BORDE" to "$TUN_SERVIDOR" port 25565 proto tcp comment 'mc-java'
ufw allow in on wg0 from "$TUN_BORDE" to "$TUN_SERVIDOR" port 19132 proto tcp comment 'mc-bedrock-tcp'
ufw allow in on wg0 from "$TUN_BORDE" to "$TUN_SERVIDOR" port 19132 proto udp comment 'mc-bedrock-udp'
ufw allow in on wg0 from "$TUN_BORDE" to "$TUN_SERVIDOR" port 19134 proto tcp comment 'mc-geyser-tcp'
ufw allow in on wg0 from "$TUN_BORDE" to "$TUN_SERVIDOR" port 19134 proto udp comment 'mc-geyser-udp'

# Métricas: solo desde el nodo de monitoreo
ufw allow in on wg0 from "$TUN_ALMACENAMIENTO" to any port 9100 proto tcp comment 'node_exporter'
ufw allow in on wg0 from "$TUN_ALMACENAMIENTO" to any port 9882 proto tcp comment 'podman_exporter'

ufw --force enable
