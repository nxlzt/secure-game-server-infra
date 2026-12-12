# Corte al nodo servidor y PROXY protocol

## Resumen

Se trasladó el rol de servidor de juego a un nodo dedicado y se verificó el camino completo desde el borde hasta los contenedores con clientes reales de Java y Bedrock. Se detectó una incompatibilidad de PROXY protocol entre Velocity y Geyser y se corrigió.

Resultado: los cinco servicios quedan accesibles solo a través del borde, por un túnel WireGuard, sin exponer ningún puerto del nodo servidor a la red local ni a Internet.

## Decisiones de diseño

1. Publicar solo en la IP del túnel. Los contenedores no publican en `0.0.0.0` ni en `127.0.0.1`.
2. Firewall por interfaz y por origen. El servidor solo acepta los puertos de juego desde la IP del borde y por el túnel.
3. Java con PROXY protocol v2, para conservar la IP real del jugador.
4. Bedrock por DNAT con MASQUERADE, sin terminar la conexión en el borde.

## Verificación progresiva

| Prueba | Método | Resultado |
|---|---|---|
| Alcance por el túnel | `nc -zv` desde el borde a cada puerto | Los tres puertos responden |
| Java con cliente real | Conexión por el borde | Entra al lobby y cambia entre servidores |
| IP real en Java | Comparar el registro de HAProxy con el del proxy | La IP de origen coincide |
| Bedrock dedicado | Cliente Bedrock en 19132 | Entra y aparece en el mundo |
| Geyser | Cliente Bedrock en 19134 | Entra tras la corrección descrita abajo |
| Reinicio del nodo servidor | Reinicio completo | Los cinco contenedores arrancan solos con el túnel |

En Bedrock se usaron también los contadores del DNAT (`iptables -t nat -L PREROUTING -n -v`). Solo incrementan con el primer paquete de cada conexión, así que indican conexiones nuevas y no volumen de tráfico.

## Incidente: Geyser se desconectaba con End of stream

Síntoma. Un cliente Bedrock por Geyser pasaba la autenticación de Floodgate, pero la conexión con el proxy se cerraba de inmediato. En el proxy no aparecía ningún evento de jugador ni errores de decodificación.

Causa. Velocity tenía `haproxy-protocol = true` y exige la cabecera PROXY en toda conexión entrante. Geyser, integrado como plugin, se conecta internamente a Velocity y tenía `use-haproxy-protocol: false`, así que no enviaba la cabecera y Velocity cerraba la conexión sin mensaje.

Corrección. Establecer `use-haproxy-protocol: true` en la configuración de Geyser y reiniciar el proxy. No se desactivó el protocolo en Velocity, porque habría roto el tráfico Java que llega con `send-proxy-v2`.

Comprobación:

```bash
podman exec proxy grep -n 'use-haproxy-protocol' /server/plugins/Geyser-Velocity/config.yml
podman exec proxy grep -n 'haproxy-protocol' /server/velocity.toml
```

Lección. Con PROXY protocol activo en el proxy, todo componente que se conecte a él, incluso uno interno, debe enviar la cabecera. Un cierre sin error en el registro suele indicar un fallo al decodificar la cabecera.

## Otras observaciones

- Los jugadores Bedrock que entran por Floodgate llevan un prefijo en el nombre. La lista blanca debe usar ese nombre.
- Los comandos de administración deben dirigirse al contenedor concreto. Un nombre inexistente solo devuelve un error inofensivo.
- El proxy escucha en todas las interfaces dentro de su contenedor, pero solo se publica en la IP del túnel y el firewall limita el origen. Velocity lo advierte y la advertencia es esperada en este diseño.
- Los secretos del proxy (clave de Floodgate y secreto de reenvío de Velocity) no forman parte del repositorio.
