# Cambio de la IP pública del sitio

## Por qué importa

La IP pública doméstica es dinámica. Cuando cambia, las reglas que dependen de ella quedan obsoletas. Una IP antigua con exención de límites puede acabar asignada a un tercero.

## Qué actualizar

1. Lista blanca de CrowdSec (`parsers/s02-enrich`). Ver [mc-whitelist.yaml.example](../config/crowdsec/mc-whitelist.yaml.example).
2. Conjunto `allow` del firewall de límites en el borde. Ver [mcguard.nft](../config/nftables/mcguard.nft).
3. Reglas de entrada de la nube que usen la IP de origen.
4. Endpoint de los peers de WireGuard que apunten a la IP pública del sitio.

## Comprobación

```bash
sudo grep -rn '<IP_ANTERIOR>' /etc/ufw /etc/haproxy /etc/nftables-* /etc/crowdsec
sudo nft list ruleset | grep -c '<IP_ANTERIOR>'      # debe devolver 0
sudo wg show wg0                                      # handshake reciente con todos los peers
```

## Mejora prevista

Resolver un nombre de DNS dinámico del hogar con un temporizador y regenerar esas listas automáticamente.
