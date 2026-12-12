#!/usr/bin/env bash
# Reglas de ufw del nodo de almacenamiento y monitoreo. Direcciones de ejemplo.
set -euo pipefail

TUN_CONTROL=10.200.0.2
TUN_SERVIDOR=10.200.0.1

ufw default deny incoming
ufw default allow outgoing
ufw logging low

ufw allow from "<IP_LAN_SERVIDOR>" to any port 51820 proto udp
ufw allow from "<IP_LAN_CONTROL>" to any port 51820 proto udp

ufw allow in on wg0 from "$TUN_CONTROL" to any port 22 proto tcp comment 'ssh-control'
ufw allow in on wg0 from "$TUN_SERVIDOR" to any port 22 proto tcp comment 'respaldos-sftp'

ufw --force enable
