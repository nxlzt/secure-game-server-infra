# Defensa del borde

El nodo de borde concentra la exposición pública. Aplica varias capas de filtrado antes de reenviar tráfico por el túnel al nodo servidor.

## Capas

1. Balanceador HAProxy en modo TCP con PROXY protocol v2, para que el proxy de juego reciba la IP real del jugador. Configuración: [haproxy.cfg](../config/haproxy/haproxy.cfg).
2. Reenvío por DNAT y MASQUERADE para Bedrock y el canal UDP de Geyser. Reglas: [borde-nat.iptables](../config/firewall/borde-nat.iptables).
3. Límites por IP en nftables. Reglas: [mcguard.nft](../config/nftables/mcguard.nft).
4. Detección y respuesta con CrowdSec: escenarios propios contra inundación de conexiones sobre el protocolo del juego. Un bouncer aplica los bloqueos en el firewall. Lista blanca de ejemplo: [mc-whitelist.yaml.example](../config/crowdsec/mc-whitelist.yaml.example). Los escenarios propios no están incluidos en este repositorio.
5. Firewall de la nube como barrera definitiva.

## Límites por IP (mcguard)

| Tráfico | Cadena | Límite de conexiones nuevas | Conexiones simultáneas | Acción |
|---|---|---|---|---|
| Java, 25565/tcp | input | 10 por segundo, ráfaga de 20 | 10 | Descarta y banea 10 minutos |
| Geyser TCP, 19134/tcp | input | 30 por segundo, ráfaga de 60 | 40 | Descarta y banea 10 minutos |
| Bedrock TCP, 19132/tcp | forward | 30 por segundo, ráfaga de 60 | 40 | Descarta y banea 10 minutos |
| Bedrock y Geyser UDP | forward | 30 flujos nuevos por segundo, y 400 paquetes por segundo por IP | No aplica | Descarta |

Detalles de diseño:

- Los baneos expiran solos a los 10 minutos.
- Una lista `allow` exime a las direcciones de confianza (el túnel y las IP de administración), para que nadie se banee a sí mismo.
- El límite de conexiones simultáneas por IP en Java se subió de 5 a 10 para evitar falsos positivos con CGNAT o grupos de jugadores en la misma red.
- Las reglas se aplican con prioridad -10, antes del resto del filtrado.

## PROXY protocol y Geyser

Cuando Geyser va detrás de un proxy que recibe PROXY protocol, Geyser debe configurarse para enviar y confiar en esa cabecera. Si no, todo el tráfico Bedrock aparece ante CrowdSec como si viniera de una sola IP y el filtrado por origen no sirve. El incidente completo está en [corte al nodo servidor](corte-al-nodo-servidor.md).

## Limitación conocida

El tráfico de Bedrock dedicado que llega por DNAT se ve en el servidor con una dirección del túnel como origen. CrowdSec no ve la IP real en ese camino. Las defensas efectivas son los límites por IP en el borde y la lista blanca del servidor. Se documenta como limitación aceptada.

## Interruptor de emergencia

Procedimiento en [interruptor-de-emergencia](../runbooks/interruptor-de-emergencia.md). Las listas de seguridad de la nube son con estado: retirar la regla de entrada impide conexiones nuevas, pero no corta las sesiones ya establecidas. Para cortarlas también hay que detener el balanceador.

## Mantenimiento

La lista blanca de CrowdSec y el conjunto `allow` de nftables dependen de la IP pública del sitio. Ver [cambio de IP pública](../runbooks/cambio-de-ip-publica.md).
