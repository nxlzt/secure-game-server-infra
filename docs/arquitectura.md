# Arquitectura

## Nodos

| Nodo | Función | Sistema de ejemplo |
|---|---|---|
| Borde | Única entrada pública. Balanceador, reenvío de puertos, límites por IP y detección de intrusos | Ubuntu en una instancia en la nube |
| Servidor | Ejecuta los contenedores de juego con Podman sin privilegios | Fedora |
| Almacenamiento y monitoreo | Recibe los respaldos y ejecuta Prometheus, Alertmanager y Grafana | Arch |
| Control | Administración por SSH y puesto de trabajo | Debian |

Los nodos de casa no exponen ningún puerto a Internet. Solo el nodo de borde tiene puertos públicos.

## Direcciones de ejemplo

| Nodo | Dirección en el túnel |
|---|---|
| Servidor | 10.200.0.1 |
| Control | 10.200.0.2 |
| Almacenamiento y monitoreo | 10.200.0.3 |
| Borde | 10.200.0.4 |

Las direcciones públicas y las de la red local aparecen como marcadores en la documentación.

## Camino del tráfico de juego

| Servicio | Puerto público | Mecanismo en el borde | Destino |
|---|---|---|---|
| Java | 25565/tcp | HAProxy con PROXY protocol v2 | Proxy Velocity |
| Geyser, canal TCP | 19134/tcp | HAProxy con PROXY protocol v2 | Proxy (Geyser) |
| Geyser, canal UDP | 19134/udp | DNAT y MASQUERADE | Proxy (Geyser) |
| Bedrock dedicado | 19132/tcp y 19132/udp | DNAT y MASQUERADE | Servidor Bedrock |

```mermaid
flowchart LR
    CJ["Cliente Java"] --> H["HAProxy con PROXY protocol v2"]
    CB["Cliente Bedrock"] --> D["DNAT y MASQUERADE"]
    subgraph Borde["Nodo de borde"]
        H
        D
    end
    H -- "WireGuard" --> P["Proxy: Velocity, Geyser, Floodgate"]
    D -- "WireGuard" --> P
    D -- "WireGuard" --> BD["Bedrock dedicado"]
    P --> S[("Servidores Java: lobby, java, survival")]
```

El tráfico Java conserva la IP real del jugador gracias al PROXY protocol. El tráfico Bedrock reenviado por DNAT llega con la dirección del túnel como origen. Para el canal TCP de Geyser se resolvió con PROXY protocol (ver [corte al nodo servidor](corte-al-nodo-servidor.md)). Para Bedrock dedicado se acepta como limitación: la protección efectiva son los límites por IP en el borde y la lista blanca del servidor.

## Capas de defensa

1. Firewall de la nube: es la barrera definitiva. Una sola regla de entrada por etapa de apertura.
2. Límites por IP en el borde (nftables): conexiones nuevas, conexiones simultáneas y paquetes por segundo.
3. Detección automática con CrowdSec: escenarios propios contra inundación de conexiones, con bloqueo aplicado por un bouncer.
4. Firewall local en cada nodo: defensa en profundidad, con reglas por interfaz y por origen.
5. Autenticación en el proxy y lista blanca en los servidores.
6. Contención del tráfico saliente de los contenedores.

## Principios de diseño

- Una sola entrada pública y el resto cerrado.
- Los contenedores publican puertos solo en la dirección del túnel, nunca en todas las interfaces.
- Un usuario de sistema distinto por función: juego, monitoreo y recepción de respaldos.
- Mínimo privilegio en los contenedores: sin capacidades, sin elevación de privilegios, con límites de recursos.
- Auditar antes de bloquear, y todo cambio remoto de firewall con reversión automática.
- Todo procedimiento automático tiene su equivalente manual documentado.
- Un respaldo no existe hasta que se restaura.
- Un interruptor de emergencia no probado no existe.

## Documentos relacionados

- [Red WireGuard](red-wireguard.md)
- [Firewall por nodo](firewall.md)
- [Contenedores](contenedores.md)
- [Defensa del borde](defensa-del-borde.md)
