# Apertura pública por etapas

## Principios

- Etapas con criterios de salida escritos antes de empezar: primero Java durante varios días, después Bedrock y Geyser.
- Una sola regla de entrada en el firewall de la nube por etapa, con el resto cerrado.
- El firewall local es defensa en profundidad. La barrera definitiva es la de la nube.
- Interruptor de emergencia probado antes de anunciar el servicio.

## Lista previa a la apertura

- El proxy exige autenticación, reenvío moderno de identidad y PROXY protocol. Los servidores no publican puertos.
- Respaldo reciente y verificado.
- Límites de conexiones por IP en el borde ajustados (ver [defensa del borde](defensa-del-borde.md)).
- IP de administración en la lista blanca de CrowdSec.
- Prueba externa desde una red móvil, a través del nombre DNS público, incluida la lista blanca de jugadores.
- Interruptor de emergencia probado en sus dos niveles: regla de la nube y detención del balanceador.

## Caracterización

Durante 3 días se revisa a diario el borde y el servidor con [revision-borde.sh](../scripts/security/revision-borde.sh) y [revision-servidor.sh](../scripts/security/revision-servidor.sh). Se miran los contadores de límites, las decisiones de CrowdSec, las IP únicas por día y los bloqueos de salida no previstos.

Criterios para pasar a Bedrock y Geyser:

- 3 días completos sin falsos positivos sin resolver.
- Sin alertas sin explicar.
- Memoria de los contenedores por debajo del 80 % de su límite.
- Sin bloqueos de salida inesperados.

## Consideración para Bedrock

El servidor Bedrock dedicado recibe el tráfico por DNAT con MASQUERADE, por lo que el servidor ve una IP del túnel y no la del jugador. CrowdSec no ve la IP real. Se documenta como limitación aceptada o se resuelve antes de abrir esa etapa.

## Estado

| Elemento | Estado |
|---|---|
| Contención saliente | Activa, con bloqueo y respaldo verificado |
| Etapa Java pública | Abierta, caracterización en curso |
| Bedrock y Geyser públicos | Pendiente de cumplir los criterios de salida |
| Conexión de un jugador real de Bedrock bajo bloqueo de salida | Pendiente |
